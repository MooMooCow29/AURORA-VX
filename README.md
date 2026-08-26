# **<u>AURORA-VX</u>**

*Requirements-driven eVTOL digital twin, embedded avionics and PIL/HIL assurance platform.*

AURORA-VX is a public, synthetic and non-flight engineering demonstrator for a civilian medical-logistics electric vertical take-off and landing vehicle. The project brings together vehicle dynamics, multirate sensing, navigation estimation, fault-tolerant control, embedded C, Stateflow supervision, model-based verification and hardware-in-the-loop communications in one traceable repository.

The current public release is **v2.2.0-rc1**. Desktop simulation, compiled-host controller qualification and protocol fault testing are implemented. Physical STM32 processor-in-the-loop and closed-loop physical hardware-in-the-loop remain planned promotion gates.

> *Safety statement: this repository is an educational portfolio project. It is not certified, flight-ready, safety-approved or suitable for controlling a physical aircraft.*

<p align="center">
  <img src="docs/assets/system_architecture.svg" alt="AURORA-VX system architecture" width="900">
</p>

## **<u>Project Purpose</u>**

AURORA-VX is intended to demonstrate the engineering process required to move from an analytical control concept to an auditable embedded implementation. The project is deliberately broader than a single controller or attractive simulation interface. Its purpose is to show how requirements, architecture, models, software, generated code, tests, fault injection and release evidence can be linked into a coherent digital thread.

The project addresses five questions:

1. Can an autonomous vehicle be modelled using explicit dynamics, sensing and energy assumptions?
2. Can control software operate from estimated state rather than simulation truth?
3. Can degraded navigation, propulsion and communications be detected and contained?
4. Can the control chain be reproduced in independently compiled embedded C?
5. Can every engineering claim be connected to a named verification artifact?

## **<u>Current Capabilities</u>**

| Area | Implemented capability |
|---|---|
| Vehicle model | Quaternion six-degree-of-freedom rigid-body dynamics, motor-speed dynamics, wind, gusts, drag and ground constraint |
| Sensors | Multirate IMU, GNSS, barometer, magnetometer, rotor-speed and sampled attitude-reference channels |
| Navigation | Operational AHRS/GNSS/barometer estimator and a shadow fifteen-state error-state Kalman filter |
| Guidance and control | Waypoint guidance, quaternion attitude control and fault-aware regularised control allocation |
| Mission supervision | Pre-flight, take-off, mission, degraded navigation, diversion, landing, controlled landing and completion modes |
| Health management | GNSS availability, rotor-effectiveness monitoring, persistence logic, energy-state monitoring and contingency events |
| Energy | State of charge, equivalent-circuit voltage, thermal dynamics and endurance estimation |
| Simulink | Programmatic model-reference architecture, typed buses, data dictionary and native avionics implementation |
| Stateflow | Independently testable mission supervisor with scenario and coverage gates |
| Embedded software | Portable C11 avionics, protocol parser and POSIX target process |
| Verification | Unit, integration, system, Monte Carlo, fault campaign, MIL, SIL, coverage, syntax and traceability gates |
| PIL/HIL | Versioned binary protocol, CRC, sequence/tick monitoring, serial host and closed-loop HIL runner |
| Evidence | Machine-readable results, qualification summaries, release report and requirement-to-test map |

## **<u>Verified Public Evidence</u>**

The repository includes summary evidence from an independently compiled POSIX target communicating through the final binary protocol:

- 5,000 controller qualification vectors.
- 9 of 9 protocol and fault-containment tests passed.
- Controller execution P99 of approximately 1.172 microseconds in the bundled qualification run.
- Host round-trip P99 of approximately 310.146 microseconds in the bundled qualification run.
- AddressSanitizer and UndefinedBehaviorSanitizer qualification passed.
- All 33 implemented requirements map to named verification artifacts.

The detailed evidence is available in:

```text
reports/v2_2/posix_pil_qualification/QUALIFICATION_REPORT.md
reports/v2_2/posix_pil_qualification/qualification.json
reports/v2_2/STATIC_RELEASE_AUDIT.md
reports/PREVALIDATION_REPORT.html
```

> *The included timing is host-platform evidence. It is not a worst-case execution-time claim for an STM32 or any flight processor.*

## **<u>Repository Structure</u>**

```text
AURORA-VX/
├── .github/                 GitHub Actions and contribution templates
├── app/                     MATLAB engineering and evidence viewers
├── architecture/            Interface-control documentation
├── calibrations/            Versioned software calibrations
├── ci/                      Desktop continuous-integration entry point
├── config/                  Mission, vehicle, sensor and assurance configuration
├── data/                    Parameter manifest and data-dictionary builder
├── docs/                    Complete engineering documentation
├── examples/                Minimal runnable demonstrations
├── firmware/                Portable C and target-specific integration boundaries
├── hardware/                Bill of materials and test-panel wiring data
├── host/                    MATLAB and Python PIL/HIL host implementations
├── interfaces/              Typed Simulink bus definitions
├── models/                  Simulink and Stateflow model builders
├── protocol/                HIL protocol specification and manifest
├── reports/                 Selected public summary evidence
├── requirements/            Requirements database and verification map
├── results/                 Runtime evidence output location
├── src/                     MATLAB reference implementation
├── tests/                   MATLAB, C and Python tests
├── validation/              Automated assurance gates
├── buildfile.m              MATLAB Build Tool assurance plan
├── CMakeLists.txt           Portable C build definition
└── AURORA_VX_startup.m      MATLAB path and project initialisation
```

## **<u>Quick Start</u>**

### **<u>MATLAB reference simulation</u>**

```matlab
cd('path/to/AURORA-VX')
AURORA_VX_startup
nominal = run_vx_reference("nominal");
combined = run_vx_reference("combined");
summary = run_vx_tests;
app = run_vx_console;
```

### **<u>Portable C target on Linux or WSL2</u>**

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
cmake -S . -B build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build/host
ctest --test-dir build/host --output-on-failure
python host/python/run_posix_pil_qualification.py --root . --samples 5000
```

### **<u>Full MATLAB assurance pipeline</u>**

```matlab
AURORA_VX_startup
buildtool release
```

The complete pipeline requires MATLAB R2025b with Simulink, Stateflow, Embedded Coder and Simulink Coverage. The licensed MATLAB gates can also be executed using the included GitHub Actions workflow, subject to MathWorks entitlement.

## **<u>Documentation</u>**

Begin with [Documentation Index](docs/README.md). The main guides are:

- [Installation and Environment Setup](docs/INSTALLATION.md)
- [Operating the Project](docs/USER_GUIDE.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Control, Estimation and Health Management](docs/CONTROL_ESTIMATION.md)
- [Verification and Assurance Case](docs/ASSURANCE_CASE.md)
- [PIL/HIL Integration Guide](docs/PIL_HIL_GUIDE.md)
- [Requirements and Traceability](docs/REQUIREMENTS_TRACEABILITY.md)
- [Development and Contribution Guide](docs/DEVELOPMENT_GUIDE.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Recruiter Demonstration Guide](docs/RECRUITER_DEMO.md)
- [Roadmap](docs/ROADMAP.md)
- [Repository Validation Record](docs/REPOSITORY_VALIDATION.md)

A comprehensive Word version using black Times New Roman throughout is provided at:

```text
docs/formatted/AURORA_VX_Engineering_Documentation.docx
```

## **<u>Claim Boundary</u>**

AURORA-VX can presently claim:

- A public synthetic eVTOL digital-twin architecture.
- A traceable MATLAB control and simulation reference.
- An independently compiled float32 C control chain.
- A resilient binary PIL/HIL protocol with fault injection.
- Automated desktop assurance gates.
- A hardware-ready STM32 integration boundary.

AURORA-VX cannot presently claim:

- Physical STM32 PIL completion.
- Closed-loop physical HIL completion.
- Target worst-case execution time.
- Measured target flash, RAM or stack usage.
- Airworthiness, certification or operational safety.
- Suitability for physical flight.

## **<u>Contributing</u>**

Read [CONTRIBUTING.md](CONTRIBUTING.md) before changing source, requirements or assurance limits. Contributions must preserve truth-estimate-command separation, add regression tests and avoid weakening verification thresholds merely to obtain a passing result.

## **<u>Licence</u>**

The source is released under the MIT License. See [LICENSE](LICENSE).

## **<u>Citation</u>**

Citation metadata is provided in [CITATION.cff](CITATION.cff).
