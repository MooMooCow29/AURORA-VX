#!/usr/bin/env python3
"""Compile and qualify the AURORA POSIX controller target over the HIL protocol."""

from __future__ import annotations

import argparse
import csv
import json
from pathlib import Path
import select
import statistics
import struct
import subprocess
import sys
import time
from typing import Optional

import numpy as np

from aurora_protocol import (
    FAULT_CLEAR,
    FAULT_DELAY_US,
    FAULT_DROP_NEXT_RESPONSE,
    Frame,
    MSG_ACTUATOR_VECTOR,
    MSG_FAULT_COMMAND,
    MSG_HEARTBEAT,
    MSG_HELLO,
    MSG_HELLO_ACK,
    MSG_RESET,
    MSG_RESET_ACK,
    MSG_SENSOR_VECTOR,
    MSG_STATUS,
    STATUS_DEADLINE_MISS,
    STATUS_DUPLICATE_SEQUENCE,
    STATUS_SEQUENCE_GAP,
    STATUS_STALE_TICK,
    StreamParser,
    pack_float_vector,
    unpack_float_vector,
)
from aurora_reference import avionics_step, qualification_vectors


class TargetProcess:
    def __init__(self, executable: Path):
        self.process = subprocess.Popen(
            [str(executable)],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            bufsize=0,
        )
        assert self.process.stdin is not None
        assert self.process.stdout is not None
        self.parser = StreamParser()

    def close(self) -> None:
        if self.process.poll() is None:
            self.process.stdin.close()
            try:
                self.process.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.process.kill()
        error = self.process.stderr.read().decode(errors="replace") if self.process.stderr else ""
        if self.process.returncode not in (0, None):
            raise RuntimeError(f"target exited with {self.process.returncode}: {error}")

    def send(self, frame: Frame, corrupt_crc: bool = False, prefix_noise: bytes = b"") -> None:
        encoded = bytearray(frame.encode())
        if corrupt_crc:
            encoded[-1] ^= 0x80
        self.process.stdin.write(prefix_noise + bytes(encoded))
        self.process.stdin.flush()

    def receive(self, timeout: float = 0.5) -> Optional[Frame]:
        deadline = time.perf_counter() + timeout
        while time.perf_counter() < deadline:
            remaining = max(0.0, deadline - time.perf_counter())
            ready, _, _ = select.select([self.process.stdout], [], [], remaining)
            if not ready:
                return None
            data = self.process.stdout.read(4096)
            if not data:
                return None
            frames = self.parser.feed(data)
            if frames:
                return frames[0]
        return None


def configure_and_build(root: Path, build: Path, sanitizers: bool = False) -> None:
    build.mkdir(parents=True, exist_ok=True)
    command = [
        "cmake",
        "-S",
        str(root),
        "-B",
        str(build),
        "-G",
        "Ninja",
        "-DCMAKE_BUILD_TYPE=Release",
        f"-DAURORA_ENABLE_SANITIZERS={'ON' if sanitizers else 'OFF'}",
    ]
    subprocess.run(command, check=True)
    subprocess.run(["cmake", "--build", str(build)], check=True)
    subprocess.run(["ctest", "--test-dir", str(build), "--output-on-failure"], check=True)


def percentile(values: list[float], q: float) -> float:
    return float(np.percentile(np.asarray(values, dtype=float), q))


def fault_payload(fault_id: int, action: int, value: int) -> bytes:
    return struct.pack("<HHI", fault_id, action, value)


def decode_actuator(frame: Frame):
    if frame.message_id != MSG_ACTUATOR_VECTOR or len(frame.payload) != 88:
        raise ValueError("invalid actuator response")
    output = np.asarray(unpack_float_vector(frame.payload, 18), dtype=float)
    execution_ns, status, deadline_misses, resets = struct.unpack("<IIII", frame.payload[72:88])
    return output, execution_ns, status, deadline_misses, resets


def require(condition: bool, message: str) -> None:
    if not condition:
        raise AssertionError(message)


def run_qualification(root: Path, build: Path, output_folder: Path, samples: int) -> dict:
    executable = build / "aurora_posix_target"
    target = TargetProcess(executable)
    records = []
    execution_ns_values: list[float] = []
    round_trip_us_values: list[float] = []
    absolute_errors: list[float] = []
    relative_errors: list[float] = []
    channel_maximum = np.zeros(18, dtype=float)
    channel_tolerance = np.asarray(
        [1.0e-5] * 6 + [5.0e-5] * 4 + [1.0] * 4 + [3.0e-3] * 4,
        dtype=float,
    )
    fault_results: dict[str, bool] = {}
    try:
        target.send(Frame(MSG_HELLO, sequence=1, tick=0))
        hello = target.receive()
        require(hello is not None and hello.message_id == MSG_HELLO_ACK, "HELLO handshake failed")
        build_id, capabilities, control_period_us, firmware_version = struct.unpack("<IIII", hello.payload)
        require(control_period_us == 20000, "unexpected control period")

        vectors = qualification_vectors(samples)
        sequence = 10
        tick = 1
        for index, vector in enumerate(vectors):
            reference = avionics_step(vector)
            frame = Frame(
                MSG_SENSOR_VECTOR,
                sequence=sequence,
                tick=tick,
                payload=pack_float_vector(vector),
            )
            start = time.perf_counter_ns()
            target.send(frame)
            response = target.receive(timeout=1.0)
            round_trip_us = (time.perf_counter_ns() - start) / 1000.0
            require(response is not None, f"missing response at sample {index}")
            actual, execution_ns, status, deadline_misses, resets = decode_actuator(response)
            difference = actual - reference
            absolute = float(np.max(np.abs(difference)))
            relative = float(np.max(np.abs(difference) / np.maximum(np.abs(reference), 1.0e-6)))
            absolute_errors.append(absolute)
            relative_errors.append(relative)
            channel_maximum = np.maximum(channel_maximum, np.abs(difference))
            execution_ns_values.append(float(execution_ns))
            round_trip_us_values.append(round_trip_us)
            records.append(
                [index, sequence, tick, absolute, relative, execution_ns, round_trip_us, status, deadline_misses, resets]
            )
            sequence += 1
            tick += 1

        max_absolute = max(absolute_errors)
        max_relative = max(relative_errors)
        channel_pass = channel_maximum <= channel_tolerance
        require(
            bool(np.all(channel_pass)),
            "C controller channel tolerance exceeded: "
            + str([(index + 1, float(channel_maximum[index]), float(channel_tolerance[index]))
                   for index in np.where(~channel_pass)[0]]),
        )

        # CRC corruption: no response should be produced.
        target.send(Frame(MSG_HEARTBEAT, sequence=sequence, tick=tick), corrupt_crc=True)
        fault_results["crc_rejected"] = target.receive(timeout=0.06) is None
        require(fault_results["crc_rejected"], "CRC-corrupted frame was not rejected")

        # Noise before a valid frame: parser must resynchronise.
        target.send(Frame(MSG_HEARTBEAT, sequence=sequence + 1, tick=tick + 1), prefix_noise=b"noise\xA5junk")
        status_frame = target.receive()
        fault_results["noise_resynchronised"] = status_frame is not None and status_frame.message_id == MSG_STATUS
        require(fault_results["noise_resynchronised"], "parser did not resynchronise")

        # Baseline frame for duplicate/stale tests.
        sequence += 2
        tick += 2
        vector = vectors[-1]
        baseline = Frame(MSG_SENSOR_VECTOR, sequence=sequence, tick=tick, payload=pack_float_vector(vector))
        target.send(baseline)
        first = target.receive()
        require(first is not None, "baseline response missing")
        first_output, *_ = decode_actuator(first)

        target.send(baseline)
        duplicate = target.receive()
        duplicate_output, _, duplicate_status, _, _ = decode_actuator(duplicate)
        fault_results["duplicate_detected"] = bool(duplicate_status & STATUS_DUPLICATE_SEQUENCE) and np.array_equal(
            first_output, duplicate_output
        )
        require(fault_results["duplicate_detected"], "duplicate sequence not contained")

        sequence += 2
        tick += 1
        target.send(Frame(MSG_SENSOR_VECTOR, sequence=sequence, tick=tick, payload=pack_float_vector(vector)))
        gap = target.receive()
        _, _, gap_status, _, _ = decode_actuator(gap)
        fault_results["sequence_gap_detected"] = bool(gap_status & STATUS_SEQUENCE_GAP)
        require(fault_results["sequence_gap_detected"], "sequence gap not detected")

        sequence += 1
        target.send(Frame(MSG_SENSOR_VECTOR, sequence=sequence, tick=tick - 2, payload=pack_float_vector(vector)))
        stale = target.receive()
        _, _, stale_status, _, _ = decode_actuator(stale)
        fault_results["stale_tick_detected"] = bool(stale_status & STATUS_STALE_TICK)
        require(fault_results["stale_tick_detected"], "stale tick not detected")

        # Drop next response.
        sequence += 1
        target.send(
            Frame(
                MSG_FAULT_COMMAND,
                sequence=sequence,
                tick=tick + 1,
                payload=fault_payload(FAULT_DROP_NEXT_RESPONSE, 1, 1),
            )
        )
        require(target.receive() is not None, "fault command acknowledgement missing")
        sequence += 1
        tick += 2
        target.send(Frame(MSG_SENSOR_VECTOR, sequence=sequence, tick=tick, payload=pack_float_vector(vector)))
        fault_results["drop_next_response"] = target.receive(timeout=0.06) is None
        require(fault_results["drop_next_response"], "drop-response fault did not act")

        # Artificial overload must produce a deadline miss.
        sequence += 1
        target.send(
            Frame(
                MSG_FAULT_COMMAND,
                sequence=sequence,
                tick=tick + 1,
                payload=fault_payload(FAULT_DELAY_US, 1, 25000),
            )
        )
        require(target.receive() is not None, "delay fault acknowledgement missing")
        sequence += 1
        tick += 2
        target.send(Frame(MSG_SENSOR_VECTOR, sequence=sequence, tick=tick, payload=pack_float_vector(vector)))
        delayed = target.receive(timeout=1.0)
        _, delayed_ns, delayed_status, delayed_misses, _ = decode_actuator(delayed)
        fault_results["deadline_miss_detected"] = bool(delayed_status & STATUS_DEADLINE_MISS) and delayed_misses >= 1 and delayed_ns >= 20_000_000
        require(fault_results["deadline_miss_detected"], "deadline miss was not detected")

        sequence += 1
        target.send(
            Frame(
                MSG_FAULT_COMMAND,
                sequence=sequence,
                tick=tick + 1,
                payload=fault_payload(FAULT_CLEAR, 0, 0),
            )
        )
        require(target.receive() is not None, "fault clear acknowledgement missing")

        # Reset and recover.
        sequence += 1
        target.send(Frame(MSG_RESET, sequence=sequence, tick=tick + 2))
        reset_ack = target.receive()
        fault_results["reset_acknowledged"] = reset_ack is not None and reset_ack.message_id == MSG_RESET_ACK
        require(fault_results["reset_acknowledged"], "reset was not acknowledged")
        sequence += 1
        tick += 3
        target.send(Frame(MSG_SENSOR_VECTOR, sequence=sequence, tick=tick, payload=pack_float_vector(vector)))
        recovered = target.receive()
        recovered_output, _, _, _, reset_count = decode_actuator(recovered)
        fault_results["post_reset_recovery"] = np.all(np.isfinite(recovered_output)) and reset_count >= 2
        require(fault_results["post_reset_recovery"], "controller did not recover after reset")

        summary = {
            "project": "AURORA-VX",
            "version": "2.2.0-rc1",
            "target": "POSIX compiled-controller surrogate",
            "samples": samples,
            "build_id": f"0x{build_id:08X}",
            "firmware_version": f"0x{firmware_version:08X}",
            "capabilities": capabilities,
            "control_period_us": control_period_us,
            "maximum_absolute_error": max_absolute,
            "maximum_relative_error": max_relative,
            "channel_maximum_absolute_error": channel_maximum.tolist(),
            "channel_absolute_tolerance": channel_tolerance.tolist(),
            "execution_ns": {
                "mean": statistics.fmean(execution_ns_values),
                "p50": percentile(execution_ns_values, 50),
                "p95": percentile(execution_ns_values, 95),
                "p99": percentile(execution_ns_values, 99),
                "maximum": max(execution_ns_values),
            },
            "round_trip_us": {
                "mean": statistics.fmean(round_trip_us_values),
                "p50": percentile(round_trip_us_values, 50),
                "p95": percentile(round_trip_us_values, 95),
                "p99": percentile(round_trip_us_values, 99),
                "maximum": max(round_trip_us_values),
            },
            "fault_tests": fault_results,
            "passed": all(fault_results.values()) and bool(np.all(channel_pass)),
            "claim_boundary": "Compiled host-process controller evidence; not microcontroller PIL or HIL.",
        }

        output_folder.mkdir(parents=True, exist_ok=True)
        with (output_folder / "posix_pil_samples.csv").open("w", newline="") as handle:
            writer = csv.writer(handle)
            writer.writerow(
                [
                    "sample",
                    "sequence",
                    "tick",
                    "absolute_error",
                    "relative_error",
                    "execution_ns",
                    "round_trip_us",
                    "status",
                    "deadline_misses",
                    "resets",
                ]
            )
            writer.writerows(records)
        (output_folder / "qualification.json").write_text(json.dumps(summary, indent=2))
        report = f"""# **<u>AURORA-VX v2.2 POSIX PIL-Surrogate Qualification</u>**

- Samples: **{samples}**
- Maximum absolute residual: **{max_absolute:.6g}**
- Maximum relative residual: **{max_relative:.6g}**
- Per-channel float32 tolerances: **PASS**
- Controller execution P99: **{summary['execution_ns']['p99'] / 1000:.3f} us**
- Host round-trip P99: **{summary['round_trip_us']['p99']:.3f} us**
- Protocol/fault tests passed: **{sum(fault_results.values())}/{len(fault_results)}**
- Overall: **{'PASS' if summary['passed'] else 'FAIL'}**

## **<u>Claim Boundary</u>**

This executes independently compiled C in a separate POSIX process through the
same binary framing intended for a physical controller. It validates generated-
interface behaviour, protocol resilience and timing instrumentation, but it is
**not** evidence from an STM32 processor and must not be called microcontroller
PIL or physical HIL.
"""
        (output_folder / "QUALIFICATION_REPORT.md").write_text(report)
        return summary
    finally:
        target.close()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--samples", type=int, default=5000)
    parser.add_argument("--sanitizers", action="store_true")
    arguments = parser.parse_args()
    root = arguments.root.resolve()
    build = root / "build" / ("host_sanitized" if arguments.sanitizers else "host")
    evidence_name = "posix_pil_sanitized" if arguments.sanitizers else "posix_pil_qualification"
    output = root / "reports" / "v2_2" / evidence_name
    configure_and_build(root, build, sanitizers=arguments.sanitizers)
    summary = run_qualification(root, build, output, arguments.samples)
    print(json.dumps(summary, indent=2))
    return 0 if summary["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
