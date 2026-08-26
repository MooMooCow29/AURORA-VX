#!/usr/bin/env python3
from __future__ import annotations

import csv
import json
from pathlib import Path
import re
import sys

import yaml

ROOT = Path(__file__).resolve().parents[2]
ISSUES: list[str] = []


def require(condition: bool, message: str) -> None:
    if not condition:
        ISSUES.append(message)


required_files = [
    "firmware/common/aurora_protocol.h",
    "firmware/common/aurora_protocol.c",
    "firmware/common/aurora_avionics.c",
    "firmware/common/aurora_target.c",
    "firmware/targets/posix_pil/main.c",
    "firmware/targets/stm32_nucleo_f446re/README.md",
    "firmware/targets/arduino_fault_panel/AuroraFaultPanel.ino",
    "host/python/run_posix_pil_qualification.py",
    "host/matlab/AuroraHilLink.m",
    "host/matlab/vxRunClosedLoopHardwareHIL.m",
    "protocol/AURORA_HIL_PROTOCOL.md",
    "protocol/protocol_manifest.json",
    "validation/protocol/vxHilProtocolGate.m",
    "validation/pil/vxPosixPILGate.m",
    "validation/hil/vxPhysicalHardwareGate.m",
]
for relative in required_files:
    require((ROOT / relative).is_file(), f"Missing required file: {relative}")

manifest = json.loads((ROOT / "protocol/protocol_manifest.json").read_text())
require(manifest["version"] == 1, "Protocol version is not 1")
require(manifest["sensor_float_count"] == 25, "Sensor vector width mismatch")
require(manifest["actuator_float_count"] == 18, "Actuator vector width mismatch")
require(manifest["control_period_us"] == 20000, "Control period mismatch")

header = (ROOT / "firmware/common/aurora_protocol.h").read_text()
require("AURORA_PROTOCOL_VERSION 1u" in header, "C protocol version mismatch")
require("AURORA_PROTOCOL_MAX_PAYLOAD 192u" in header, "C payload maximum mismatch")
avionics_header = (ROOT / "firmware/common/aurora_avionics.h").read_text()
require("AURORA_AVIONICS_INPUT_COUNT 25u" in avionics_header, "C input width mismatch")
require("AURORA_AVIONICS_OUTPUT_COUNT 18u" in avionics_header, "C output width mismatch")
require("AURORA_CONTROL_PERIOD_US 20000u" in avionics_header, "C control period mismatch")

primary = json.loads((ROOT / "reports/v2_2/posix_pil_qualification/qualification.json").read_text())
sanitized = json.loads((ROOT / "reports/v2_2/posix_pil_sanitized/qualification.json").read_text())
require(primary["passed"] is True, "Primary compiled-target qualification failed")
require(primary["samples"] >= 5000, "Primary qualification has fewer than 5000 samples")
require(all(primary["fault_tests"].values()), "One or more primary protocol fault tests failed")
require(sanitized["passed"] is True, "Sanitizer qualification failed")
require(sanitized["samples"] >= 500, "Sanitizer qualification has fewer than 500 samples")

requirements = list(csv.DictReader((ROOT / "requirements/requirements_v2.csv").open()))
mappings = list(csv.DictReader((ROOT / "requirements/verification_map.csv").open()))
implemented = [row for row in requirements if row["Status"] == "Implemented"]
planned = [row for row in requirements if row["Status"] == "Planned"]
mapping_by_id = {row["RequirementID"]: row for row in mappings}
missing_mappings = [row["RequirementID"] for row in implemented if row["RequirementID"] not in mapping_by_id]
require(not missing_mappings, f"Implemented requirements without mapping: {missing_mappings}")
for row in mappings:
    require((ROOT / row["TestArtifact"]).is_file(), f"Missing mapped test: {row['TestArtifact']}")

workflow = yaml.safe_load((ROOT / ".github/workflows/matlab-validation.yml").read_text())
require(isinstance(workflow, dict), "Workflow YAML did not parse")
workflow_text = (ROOT / ".github/workflows/matlab-validation.yml").read_text()
for phrase in ["run_posix_pil_qualification.py", "--sanitizers", "tasks: release"]:
    require(phrase in workflow_text, f"Workflow missing: {phrase}")

buildfile = (ROOT / "buildfile.m").read_text()
for task in ["protocol", "posixPIL", "hardwareReadiness", "physicalHardware", "hardwareRelease"]:
    require(f'plan("{task}")' in buildfile or f"function {task}Task" in buildfile, f"Build task missing: {task}")

matlab_files = [path for path in ROOT.rglob("*.m") if "legacy_v1" not in path.parts]
filename_mismatches = []
for path in matlab_files:
    source = path.read_text(errors="replace")
    class_match = re.search(r"^\s*classdef\s+(\w+)", source, re.MULTILINE)
    function_match = re.search(
        r"^\s*function(?:\s+\[[^\]]+\]|\s+\w+)?\s*=\s*(\w+)|^\s*function\s+(\w+)",
        source,
        re.MULTILINE,
    )
    symbol = class_match.group(1) if class_match else None
    if symbol is None and function_match:
        symbol = function_match.group(1) or function_match.group(2)
    if symbol and symbol != path.stem:
        filename_mismatches.append((str(path.relative_to(ROOT)), symbol))
require(not filename_mismatches, f"MATLAB filename/symbol mismatches: {filename_mismatches}")

report = {
    "project": "AURORA-VX",
    "version": "2.2.0-rc1",
    "configuration": "CFG-VX-2P2-HIL",
    "issues": ISSUES,
    "passed": not ISSUES,
    "new_release_matlab_files": len(matlab_files),
    "requirements": {
        "total": len(requirements),
        "implemented": len(implemented),
        "planned": len(planned),
        "mapped": len(mappings),
        "missing_implemented_mappings": missing_mappings,
    },
    "posix_qualification": {
        "samples": primary["samples"],
        "execution_p99_ns": primary["execution_ns"]["p99"],
        "round_trip_p99_us": primary["round_trip_us"]["p99"],
        "fault_tests_passed": sum(primary["fault_tests"].values()),
        "fault_tests_total": len(primary["fault_tests"]),
    },
    "sanitizer_qualification": {
        "samples": sanitized["samples"],
        "passed": sanitized["passed"],
    },
    "workflow_yaml": "PASS",
    "physical_hardware_evidence": "PENDING",
}

output_json = ROOT / "reports/v2_2/STATIC_RELEASE_AUDIT.json"
output_md = ROOT / "reports/v2_2/STATIC_RELEASE_AUDIT.md"
output_json.write_text(json.dumps(report, indent=2))
lines = [
    "# **<u>AURORA-VX v2.2 Static Release Audit</u>**",
    "",
    f"- Result: **{'PASS' if report['passed'] else 'FAIL'}**",
    f"- New-release MATLAB files inspected: **{len(matlab_files)}**",
    f"- Requirements: **{len(implemented)} implemented / {len(planned)} planned**",
    f"- Implemented requirements mapped: **{len(implemented) - len(missing_mappings)}/{len(implemented)}**",
    f"- Compiled qualification vectors: **{primary['samples']}**",
    f"- Controller execution P99: **{primary['execution_ns']['p99'] / 1000:.3f} us**",
    f"- Host round-trip P99: **{primary['round_trip_us']['p99']:.3f} us**",
    f"- Protocol/fault tests: **{sum(primary['fault_tests'].values())}/{len(primary['fault_tests'])}**",
    f"- Sanitizer qualification: **{'PASS' if sanitized['passed'] else 'FAIL'}**",
    "- Physical STM32 PIL/HIL: **PENDING**",
    "",
    "## **<u>Claim Boundary</u>**",
    "",
    "The static and POSIX evidence is passing. Physical processor and closed-loop hardware evidence is intentionally pending and is not inferred from the compiled host-process result.",
]
if ISSUES:
    lines += ["", "## **<u>Issues</u>**", ""] + [f"- {issue}" for issue in ISSUES]
output_md.write_text("\n".join(lines) + "\n")
print(json.dumps(report, indent=2))
sys.exit(0 if report["passed"] else 1)
