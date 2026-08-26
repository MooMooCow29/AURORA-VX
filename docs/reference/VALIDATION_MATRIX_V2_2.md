# **<u>AURORA-VX v2.2 validation matrix</u>**

| Gate | Environment | Evidence | Current state |
|---|---|---|---|
| C Release build | GCC / CMake / Ninja | Build log and CTest | PASS |
| C protocol unit and fuzz tests | Host | `tests/c/test_protocol.c` | PASS |
| C avionics unit tests | Host | `tests/c/test_avionics.c` | PASS |
| Python protocol tests | Host | `tests/python/test_hil_protocol.py` | PASS |
| Compiled controller comparison | POSIX process | `qualification.json` | PASS, 5,000 vectors |
| Protocol fault containment | POSIX process | `qualification.json` | PASS, 9/9 |
| Sanitizer campaign | ASan and UBSan | `posix_pil_sanitized` | PASS, 500 vectors |
| MATLAB protocol codec | MATLAB R2025b | `hil_protocol_gate.mat` | Pending native run |
| Complete inherited v2.1 gates | MATLAB/Simulink | Release report | Pending native run |
| STM32 serial PIL | Physical target | `physical_hardware_gate.mat` | Planned |
| Closed-loop hardware HIL | MATLAB + physical target | `closed_loop_hil.mat` | Planned |

## **<u>Promotion rule</u>**

`2.2.0-rc1` may be presented as a compiled-controller and HIL-infrastructure
release. Promotion to `2.2.0` final requires both physical gates to pass.
