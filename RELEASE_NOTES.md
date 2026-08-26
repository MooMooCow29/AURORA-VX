# **<u>AURORA-VX v2.2.0-rc1 Release Notes</u>**

*Public, synthetic, non-flight and non-certified engineering demonstrator.*

## **<u>Release Purpose</u>**

Version 2.2.0-rc1 extends AURORA-VX from desktop model-based assurance into a hardware-ready processor-in-the-loop and hardware-in-the-loop architecture. The release adds a portable C controller target, a versioned binary communication protocol, fault injection, serial host tooling, physical-target integration boundaries and auditable promotion gates.

## **<u>Principal Additions</u>**

- Portable C11 avionics controller using the established 25-input and 18-output interface.
- CRC-16 protected binary framing with protocol version, message identity, sequence number and control tick.
- C, Python and MATLAB protocol implementations.
- POSIX target process for independently compiled controller qualification.
- MATLAB serial link for physical processor-in-the-loop testing.
- Closed-loop MATLAB plant host for physical hardware-in-the-loop operation.
- Reset, deadline, sequence-gap, duplicate, stale-tick, response-loss and corruption monitoring.
- STM32 Nucleo-F446RE integration contract.
- Arduino Uno fault-panel firmware for test-support equipment.
- Hardware-readiness and physical-hardware release gates.
- Comprehensive public documentation and GitHub contribution infrastructure.

## **<u>Bundled Qualification Evidence</u>**

| Measure | Result |
|---|---:|
| Compiled controller vectors | 5,000 |
| Protocol and fault tests | 9/9 passed |
| Controller execution P99 | 1.172 microseconds |
| Host round-trip P99 | 310.146 microseconds |
| Sanitizer qualification | Passed, 500 vectors |
| Implemented requirements mapped | 33/33 |

*Timing values are properties of the bundled host run. They are not target worst-case execution-time claims.*

## **<u>Promotion Status</u>**

| Capability | Status |
|---|---|
| Portable C Release build | Passed |
| C unit tests | Passed |
| Python protocol tests | Passed |
| POSIX compiled-controller qualification | Passed |
| Protocol fault campaign | Passed |
| Address and undefined-behaviour sanitizers | Passed |
| Requirements traceability | Passed |
| Licensed MATLAB release pipeline | Pending environment execution |
| STM32 processor-in-the-loop | Planned |
| Closed-loop physical hardware-in-the-loop | Planned |

## **<u>Known Restrictions</u>**

- The repository must not be used to control a physical aircraft.
- Physical STM32 results are not inferred from POSIX host evidence.
- Host timing is not a target WCET measurement.
- Generated Simulink and project assets remain dependent on the installed MATLAB release.
- The experimental fifteen-state ESKF remains shadow-only until target MATLAB qualification is reproduced.

## **<u>Upgrade Guidance</u>**

This GitHub-ready revision intentionally excludes nested historical releases, local build directories, virtual environments, generated MATLAB caches, raw runtime results and ZIP archives. Git history and GitHub Releases should be used for version history instead.
