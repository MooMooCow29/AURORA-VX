# **<u>ADR-002: Candidate ESKF qualification gate</u>**

## **<u>Decision</u>**

The candidate raw-IMU 15-state ESKF remains isolated from guidance and control
until the MATLAB-native statistical campaign passes.

## **<u>Evidence available</u>**

An independent 100-trial Python translation produced zero divergences and
passed all declared error and recovery criteria.

## **<u>Why it remains gated</u>**

Independent numerical agreement is valuable but does not prove:

- MATLAB release compatibility;
- identical floating-point behaviour;
- correct project path resolution;
- identical sensor update scheduling;
- absence of MATLAB implementation defects.

## **<u>Promotion rule</u>**

The ESKF may become an operational estimator variant only when:

1. `vxSyntaxGate` passes;
2. all MATLAB tests pass;
3. the native 100-trial campaign passes;
4. innovation statistics remain credible;
5. a closed-loop mission campaign passes with the ESKF selected;
6. regression evidence is stored against the release configuration.
