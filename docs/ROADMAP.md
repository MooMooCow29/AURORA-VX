# **<u>Development Roadmap</u>**

*Roadmap items are ordered by evidence value rather than visual novelty.*

## **<u>v2.3 - Physical Target Promotion</u>**

- Integrate portable C on STM32 Nucleo-F446RE.
- Record firmware identity and checksum.
- Run 5,000-vector physical PIL.
- Measure target execution-time distributions.
- Measure flash, RAM and stack high-water usage.
- Exercise reset, watchdog and transport faults.
- Run closed-loop combined-fault HIL.

## **<u>v2.4 - Real-Time Plant and Network Impairment</u>**

- Add deterministic sensor and transport delay models.
- Add burst loss and reordering campaigns.
- Add real-time host scheduling evidence.
- Add target clock-drift and timestamp-consistency checks.
- Add CAN transport variant alongside serial.

## **<u>v2.5 - Estimator Promotion</u>**

- Reproduce ESKF Monte Carlo results in MATLAB.
- Implement independent Simulink ESKF.
- Add normalized innovation squared and consistency analysis.
- Compare operational estimator and ESKF during closed-loop missions.
- Define promotion criteria and rollback strategy.

## **<u>v3.0 - Adaptive Digital Twin</u>**

- Introduce parameter identification for motor, drag and battery states.
- Separate offline model calibration from online adaptation.
- Add uncertainty bounds to identified parameters.
- Validate adaptation against controlled injected parameter changes.
- Prevent adaptive states from bypassing safety limits.

## **<u>Longer-Term Research</u>**

- Formal property checking for supervisory transitions.
- Robust or constrained control comparison.
- Higher-fidelity propulsion and battery models.
- Sensor redundancy and analytical redundancy.
- Real-time 3D visualisation.
- University-laboratory HIL through Speedgoat or equivalent equipment.
