# **<u>Repository Validation Record</u>**

*Validation date: 26 July 2026. This record applies to the GitHub-ready v2.2.0-rc1 source revision.*

## **<u>Validation Purpose</u>**

This record identifies the checks performed on the public repository before packaging. It distinguishes checks executed in the packaging environment from MATLAB, Simulink and physical-hardware gates that remain environment-dependent.

## **<u>Executed Repository Checks</u>**

| Check | Result |
|---|---|
| Public repository audit | Passed |
| Broken relative Markdown links | None found |
| Uncontrolled Markdown headings | None found |
| Forbidden archives, caches and local build products | None found |
| Personal absolute paths | None found |
| Secret-pattern scan | Passed |
| Employer-reference scan | Passed |
| Workflow YAML parsing | Passed |
| Implemented requirement mappings | 33 of 33 |
| Word-document accessibility audit | Passed with no findings |
| Word-document visual inspection | 26 of 26 pages inspected |

## **<u>Executed Portable Software Checks</u>**

A clean Release configuration was generated using CMake and Ninja. The following tests were then executed:

```text
cmake -S . -B build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build/host
ctest --test-dir build/host --output-on-failure
python -m unittest tests/python/test_hil_protocol.py
```

Results:

- C protocol test: passed.
- C avionics-controller test: passed.
- Python protocol tests: three of three passed.
- Compiled controller qualification: 5,000 vectors passed declared channel tolerances.
- Protocol and fault campaign: nine of nine passed.
- Sanitizer campaign: 500 vectors passed with address and undefined-behaviour instrumentation.

## **<u>Bundled Qualification Measures</u>**

| Measure | Result |
|---|---:|
| Controller execution P99 | 1.172 microseconds |
| Host round-trip P99 | 310.146 microseconds |
| Declared control period | 20 milliseconds |
| Compiled-controller result | Passed |
| Sanitizer result | Passed |

*The timing values are host-run evidence. They are not a worst-case execution-time statement for an STM32 or any flight processor.*

## **<u>Checks Not Executed in the Packaging Environment</u>**

The packaging environment did not contain MATLAB, Simulink, Stateflow, Embedded Coder or Simulink Coverage. Consequently, this record does not claim execution of:

- MATLAB Code Analyzer and syntax gate.
- MATLAB regression tests.
- MATLAB user-interface rendering.
- Simulink model generation or compilation.
- MATLAB-native ESKF campaign.
- Native Simulink MIL comparison.
- Simulink coverage.
- Embedded Coder generation.
- SIL comparison.
- Physical STM32 processor-in-the-loop.
- Closed-loop physical hardware-in-the-loop.

These gates are supplied in `buildfile.m` and the GitHub Actions workflow. They must pass in the declared licensed environment before release-candidate promotion.

## **<u>Reproduction Commands</u>**

Repository audit:

```text
python tools/repository_audit.py
```

Static assurance audit:

```text
python reports/v2_2/static_release_audit.py
```

Compiled target qualification:

```text
python host/python/run_posix_pil_qualification.py --root . --samples 5000
```

MATLAB release-candidate gate:

```matlab
AURORA_VX_startup
buildtool release
```

Physical-hardware promotion:

```matlab
setenv("AURORA_HIL_PORT","COM5")
buildtool hardwareRelease
```

## **<u>Release Decision</u>**

The repository is suitable for public GitHub publication as **v2.2.0-rc1**. Portable software and documentation checks are passing. MATLAB-native and physical-hardware promotion gates remain explicitly pending and must not be inferred from the passing host evidence.
