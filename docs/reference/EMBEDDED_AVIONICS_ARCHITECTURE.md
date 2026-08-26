# **<u>Embedded avionics architecture</u>**

## **<u>Purpose</u>**

The v2.1 architecture separates the accepted desktop reference from a second
implementation intended for Model-Based Design and generated-code assurance.

```text
Desktop MATLAB reference
    ├── vxGuidance
    ├── vxFlightController
    └── vxControlAllocator
               │
               │ deterministic qualification vectors
               ▼
Independent native Simulink avionics
    ├── Guidance Native
    ├── Flight Control Native
    └── Control Allocation Native
               │
               ├── Normal-mode MIL
               ├── ERT C generation
               └── Model-reference SIL
```

## **<u>Qualification interface</u>**

### **<u>Input vector: 25 elements</u>**

| Elements | Meaning |
|---:|---|
| 1–3 | Estimated ENU position |
| 4–6 | Estimated ENU velocity |
| 7–10 | Estimated body-to-world quaternion |
| 11–13 | Estimated body angular rate |
| 14–16 | Current target position |
| 17 | Encoded mission mode |
| 18–21 | Estimated rotor effectiveness |
| 22–25 | Previous rotor thrust commands |

### **<u>Output vector: 18 elements</u>**

| Elements | Meaning |
|---:|---|
| 1–3 | Velocity command |
| 4–6 | Acceleration command |
| 7–10 | Requested total thrust and moments |
| 11–14 | Rotor-speed commands |
| 15–18 | Requested-minus-achieved wrench residual |

## **<u>Independence rule</u>**

The native implementation may use the same accepted equations and calibration
values, but it may not call the desktop algorithm functions. Independence is
checked by source inspection and by the separate model boundary.

## **<u>Assurance sequence</u>**

1. Generate directed and randomized qualification vectors.
2. Evaluate the MATLAB reference.
3. Execute native Simulink in Normal mode.
4. Compare all output channels.
5. Collect structural coverage.
6. Generate ERT C.
7. Execute the Model block in SIL mode.
8. Compare Normal and SIL outputs.
9. Retain all inputs, outputs and residuals.

## **<u>Current limitation</u>**

The code-generation-compatible blocks contain compiled constants. This avoids a
hidden dependency on the desktop configuration structure during the first
independent comparison. External calibration ownership is a later controlled
change.
