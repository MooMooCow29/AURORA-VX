# **<u>Industry-standard assessment</u>**

AURORA-VX v2.1 is designed to look credible to experienced control, embedded
software and systems engineers because it answers more than “does the vehicle
move?”

## **<u>Questions the release is structured to answer</u>**

- Which requirement owns each claimed capability?
- Is the Simulink implementation independent from the reference?
- Which branches and conditions were actually exercised?
- Can the model generate C without manual source edits?
- Does generated host code agree with Normal-mode execution?
- Which evidence belongs to the exact configuration under review?
- What remains unproven until PIL or HIL?

## **<u>Strongest evidence sequence</u>**

1. Requirement and verification mapping.
2. Independent native Simulink architecture.
3. Stateflow scenario qualification.
4. Native MIL channel residuals.
5. Structural coverage report.
6. Generated C and artifact inventory.
7. Normal-versus-SIL comparison.
8. Release report with a deliberate fail-closed decision.

## **<u>What prevents an industry-standard claim today</u>**

The project still lacks target-processor evidence, measured WCET, memory
high-water marks, communications testing and HIL. Therefore, v2.1 approximates
an industry workflow but must not be described as an industry-qualified flight
system.
