# **<u>Verification and Assurance Case</u>**

*The assurance case defines what evidence is required before a capability may be claimed.*

## **<u>1. Assurance Strategy</u>**

AURORA-VX uses layered verification:

1. Static source and syntax checks.
2. Unit tests for numerical functions and component logic.
3. Integration tests for data dictionaries, estimators and model builders.
4. System tests for nominal and combined-fault missions.
5. Monte Carlo and randomized fault campaigns.
6. MATLAB-versus-Simulink model-in-the-loop comparison.
7. Normal-versus-SIL generated-code comparison.
8. Portable independently compiled C comparison.
9. Protocol corruption and timing-fault qualification.
10. Planned physical PIL and closed-loop HIL promotion.

## **<u>2. Build Tool Release Gate</u>**

The release plan is defined in `buildfile.m`. `buildtool release` creates the desktop release-candidate evidence. `buildtool hardwareRelease` adds the physical hardware gate.

Mandatory desktop tasks include syntax, tests, UI, Simulink, ESKF, MIL, traceability, randomized faults, native models, Stateflow, coverage, code generation, SIL, timing, protocol, POSIX PIL and hardware readiness.

## **<u>3. Evidence Classes</u>**

| Evidence class | Typical artifact |
|---|---|
| Static analysis | Code Analyzer JSON and repository audit |
| Functional test | JUnit XML and MATLAB test result |
| Simulation | Mission MAT, CSV and verification table |
| Statistical | Monte Carlo summary JSON and distributions |
| Model equivalence | MIL and native-MIL comparison MAT |
| Generated code | Build reports and source inventory |
| Structural coverage | Decision, condition and MC/DC reports |
| Compiled target | Qualification JSON and summary report |
| Traceability | Requirement audit MAT and CSV |
| Physical hardware | Serial PIL and closed-loop HIL result files |

## **<u>4. Pass/Fail Philosophy</u>**

The release report reads the internal pass field of each gate. An artifact that exists but reports failure remains failed. Missing mandatory evidence is failed or pending according to the declared release level.

Thresholds must not be weakened solely to obtain a passing dashboard. A change to a threshold requires an engineering rationale, updated requirement and recorded review.

## **<u>5. Statistical ESKF Qualification</u>**

The ESKF campaign varies initial state errors, IMU biases, sensor noise, GNSS-outage timing and measurement outliers. Metrics include divergence rate, position RMSE, outage growth, attitude error, recovery time, outlier rejection and nominal acceptance.

Independent qualification evidence is retained in `reports/independent_eskf_qualification/`. The MATLAB-native campaign must reproduce acceptable behaviour before the ESKF may leave shadow mode.

## **<u>6. Fault Campaign</u>**

The randomized mission campaign varies vehicle mass, wind, gusts, outage timing, outage duration, degraded rotor, fault time and effectiveness. Release criteria include mission success rate, outage error percentile, rotor-detection latency percentile and final state-of-charge percentile.

Worst and failed runs are retained for diagnosis.

## **<u>7. MIL, SIL and Compiled-Target Equivalence</u>**

The project distinguishes three comparisons:

- MATLAB reference versus Simulink MIL.
- Normal-mode Simulink versus model-reference SIL.
- MATLAB/Python reference versus independently compiled float32 C.

Different implementations use different justified tolerances. Near-zero channels require absolute tolerances because a relative error can be misleading.

## **<u>8. Coverage</u>**

The native avionics and Stateflow supervisor are intended to collect decision, condition and MC/DC evidence. Stateflow scenarios are executed from fresh state to avoid irreversible transitions preventing unrelated paths from being tested.

Coverage measures test exercise, not system correctness. It is combined with functional assertions and back-to-back comparisons.

## **<u>9. Current Promotion State</u>**

The public repository contains desktop and compiled-host assurance infrastructure. Physical STM32 PIL and closed-loop HIL requirements remain `Planned` and must remain visibly pending until evidence is produced.

## **<u>10. Prohibited Claims</u>**

The project must not be described as certified, flight-ready, production-safe, airworthy or physically hardware-validated unless the corresponding evidence exists and an appropriate independent process supports the claim.
