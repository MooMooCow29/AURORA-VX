"""AURORA-VX v2.2 binary HIL protocol reference implementation."""

from __future__ import annotations

from dataclasses import dataclass
import struct
from typing import Iterable

SYNC = b"\xA5\x5A"
VERSION = 1
HEADER_STRUCT = struct.Struct("<2sBBBBHII")
CRC_STRUCT = struct.Struct("<H")
MAX_PAYLOAD = 192

MSG_HELLO = 0x01
MSG_HELLO_ACK = 0x02
MSG_SENSOR_VECTOR = 0x10
MSG_ACTUATOR_VECTOR = 0x11
MSG_HEARTBEAT = 0x12
MSG_STATUS = 0x13
MSG_FAULT_COMMAND = 0x20
MSG_RESET = 0x21
MSG_RESET_ACK = 0x22

STATUS_DUPLICATE_SEQUENCE = 1 << 0
STATUS_SEQUENCE_GAP = 1 << 1
STATUS_STALE_TICK = 1 << 2
STATUS_SOLVER_FAILURE = 1 << 3
STATUS_DEADLINE_MISS = 1 << 4
STATUS_RESET_OCCURRED = 1 << 5
STATUS_FAULT_ACTIVE = 1 << 6

FAULT_CLEAR = 0
FAULT_DELAY_US = 1
FAULT_DROP_NEXT_RESPONSE = 2
FAULT_FORCE_RESET = 3
FAULT_FORCE_STATUS = 4


def crc16_ccitt_false(data: bytes) -> int:
    crc = 0xFFFF
    for byte in data:
        crc ^= byte << 8
        for _ in range(8):
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF if crc & 0x8000 else (crc << 1) & 0xFFFF
    return crc


@dataclass(frozen=True)
class Frame:
    message_id: int
    sequence: int = 0
    tick: int = 0
    payload: bytes = b""
    flags: int = 0
    version: int = VERSION

    def encode(self) -> bytes:
        if len(self.payload) > MAX_PAYLOAD:
            raise ValueError("payload exceeds protocol maximum")
        header = HEADER_STRUCT.pack(
            SYNC,
            self.version,
            self.message_id,
            self.flags,
            0,
            len(self.payload),
            self.sequence,
            self.tick,
        )
        crc = crc16_ccitt_false(header[2:] + self.payload)
        return header + self.payload + CRC_STRUCT.pack(crc)


class StreamParser:
    def __init__(self) -> None:
        self.buffer = bytearray()
        self.crc_errors = 0
        self.length_errors = 0
        self.version_errors = 0
        self.discarded_bytes = 0

    def feed(self, data: bytes) -> list[Frame]:
        self.buffer.extend(data)
        frames: list[Frame] = []
        while True:
            sync_index = self.buffer.find(SYNC)
            if sync_index < 0:
                if self.buffer and self.buffer[-1] == SYNC[0]:
                    self.discarded_bytes += len(self.buffer) - 1
                    self.buffer[:] = self.buffer[-1:]
                else:
                    self.discarded_bytes += len(self.buffer)
                    self.buffer.clear()
                break
            if sync_index:
                self.discarded_bytes += sync_index
                del self.buffer[:sync_index]
            if len(self.buffer) < HEADER_STRUCT.size:
                break
            sync, version, message_id, flags, _reserved, payload_length, sequence, tick = HEADER_STRUCT.unpack(
                self.buffer[: HEADER_STRUCT.size]
            )
            if sync != SYNC:
                del self.buffer[0]
                continue
            if payload_length > MAX_PAYLOAD:
                self.length_errors += 1
                del self.buffer[:2]
                continue
            total = HEADER_STRUCT.size + payload_length + CRC_STRUCT.size
            if len(self.buffer) < total:
                break
            raw = bytes(self.buffer[:total])
            del self.buffer[:total]
            if version != VERSION:
                self.version_errors += 1
                continue
            received_crc = CRC_STRUCT.unpack(raw[-2:])[0]
            calculated_crc = crc16_ccitt_false(raw[2:-2])
            if received_crc != calculated_crc:
                self.crc_errors += 1
                continue
            frames.append(
                Frame(
                    message_id=message_id,
                    sequence=sequence,
                    tick=tick,
                    payload=raw[HEADER_STRUCT.size:-2],
                    flags=flags,
                    version=version,
                )
            )
        return frames


def pack_float_vector(values: Iterable[float]) -> bytes:
    values_tuple = tuple(float(value) for value in values)
    return struct.pack(f"<{len(values_tuple)}f", *values_tuple)


def unpack_float_vector(payload: bytes, count: int) -> tuple[float, ...]:
    expected = count * 4
    if len(payload) < expected:
        raise ValueError(f"payload has {len(payload)} bytes; expected at least {expected}")
    return struct.unpack(f"<{count}f", payload[:expected])
