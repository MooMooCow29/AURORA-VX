# **<u>Documentation Index</u>**

*This directory contains the controlled public documentation for AURORA-VX v2.2.0-rc1.*

## **<u>Primary Guides</u>**

| Document | Purpose |
|---|---|
| [INSTALLATION.md](INSTALLATION.md) | Host requirements, MATLAB products, Linux/WSL setup and dependency installation |
| [USER_GUIDE.md](USER_GUIDE.md) | Running simulations, interfaces, assurance tasks and evidence export |
| [ARCHITECTURE.md](ARCHITECTURE.md) | System decomposition, interfaces, data ownership and execution boundaries |
| [CONTROL_ESTIMATION.md](CONTROL_ESTIMATION.md) | Plant, sensors, estimators, guidance, controller, allocator and health logic |
| [ASSURANCE_CASE.md](ASSURANCE_CASE.md) | Release gates, pass criteria, evidence classes and claim boundaries |
| [PIL_HIL_GUIDE.md](PIL_HIL_GUIDE.md) | Binary protocol, POSIX PIL, STM32 integration and closed-loop HIL |
| [REQUIREMENTS_TRACEABILITY.md](REQUIREMENTS_TRACEABILITY.md) | Requirements hierarchy and verification mapping process |
| [DEVELOPMENT_GUIDE.md](DEVELOPMENT_GUIDE.md) | Coding standards, branching, tests and release workflow |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Common MATLAB, Simulink, CMake, Python and serial faults |
| [RECRUITER_DEMO.md](RECRUITER_DEMO.md) | Ten-minute technical demonstration and discussion prompts |
| [ROADMAP.md](ROADMAP.md) | Planned physical-target, timing and adaptive-twin development |
| [PROJECT_STATUS.md](PROJECT_STATUS.md) | Current implementation state and pending promotion gates |
| [REPOSITORY_VALIDATION.md](REPOSITORY_VALIDATION.md) | Executed packaging checks, portable tests and pending native gates |
| [DOCUMENTATION_STYLE.md](DOCUMENTATION_STYLE.md) | Repository documentation rules and formatted-document conventions |
| [PUBLISHING_GUIDE.md](PUBLISHING_GUIDE.md) | Final GitHub publication process and release checklist |

## **<u>Controlled Specifications</u>**

- [PIL/HIL Architecture](PIL_HIL_ARCHITECTURE.md)
- [Physical Target Bring-Up](PHYSICAL_TARGET_BRINGUP.md)
- [Claim Boundaries](CLAIM_BOUNDARIES_V2_2.md)
- [HIL Protocol Specification](../protocol/AURORA_HIL_PROTOCOL.md)
- [Interface Control Document](../architecture/interface_control_document.md)

## **<u>Formatted Documentation</u>**

The complete engineering-documentation package is available in Word format:

```text
formatted/AURORA_VX_Engineering_Documentation.docx
```

The Word document uses black Times New Roman throughout. All titles are bold and underlined. Notes and annotations are italicised.

> *GitHub controls the font used to display Markdown. The Markdown source therefore preserves the requested heading hierarchy but cannot force the browser to render Times New Roman.*

## **<u>Reference Notes</u>**

The `reference/` directory contains current lower-level assurance and architecture records that support the primary guides:

- [ESKF Promotion Decision](reference/ARCHITECTURE_DECISION_ESKF.md)
- [MIL Independence Decision](reference/ARCHITECTURE_DECISION_MIL.md)
- [Code Generation and SIL Assurance](reference/CODE_GENERATION_SIL_ASSURANCE.md)
- [Embedded Avionics Architecture](reference/EMBEDDED_AVIONICS_ARCHITECTURE.md)
- [Execution and Repair Protocol](reference/EXECUTION_AND_REPAIR_PROTOCOL.md)
- [GitHub MATLAB Validation](reference/GITHUB_VALIDATION.md)
- [Industry-Standard Assessment](reference/INDUSTRY_STANDARD_ASSESSMENT.md)
- [Known Issues](reference/KNOWN_ISSUES.md)
- [Independent Numerical Cross-Check](reference/NUMERICAL_CROSSCHECK.md)
- [Stateflow Supervisor Design](reference/STATEFLOW_SUPERVISOR_DESIGN.md)
- [v2.2 Validation Matrix](reference/VALIDATION_MATRIX_V2_2.md)
- [Release Notes](../RELEASE_NOTES.md)
