# **<u>ADR-003: MIL bridge before native Simulink implementation</u>**

## **<u>Decision</u>**

Version 2 uses an executable Simulink bridge that invokes the shared MATLAB
reference core.

## **<u>Purpose</u>**

The bridge validates:

- programmatic model generation;
- Simulink loading and update;
- time-series input handling;
- deterministic Simulink execution;
- output transfer;
- back-to-back tolerance infrastructure.

## **<u>Restriction</u>**

Because the bridge shares the reference algorithm, it is not independent
implementation equivalence. It must not be presented as SIL, generated-code
or native-block verification.

## **<u>Next step</u>**

Replace Guidance, Flight Control and Control Allocation with native referenced
Simulink models. Then compare their outputs against the MATLAB reference using
the same qualification vectors before proceeding to Embedded Coder.
