# **<u>System Architecture</u>**

*The architecture is organised around explicit ownership of truth, estimates, commands, health information and verification evidence.*

## **<u>1. Architectural Principles</u>**

AURORA-VX follows these principles:

1. Plant truth is restricted to the simulation environment and verification functions.
2. Guidance and control consume estimated state, never direct plant truth.
3. Asynchronous sensor interfaces carry timestamp, sequence, validity and update information.
4. Experimental algorithms remain isolated until qualification supports promotion.
5. Faults are introduced through declared test interfaces rather than hidden parameter changes.
6. Every implemented requirement maps to a test artifact and expected evidence artifact.
7. Generated or compiled outputs are treated as products of controlled source, not manually edited authorities.

## **<u>2. Functional Decomposition</u>**

The principal data path is:

```text
Environment and plant truth
        |
        v
Multirate sensor model
        |
        v
Operational navigation estimator -------- Shadow ESKF
        |
        v
Mission supervisor -> Guidance -> Flight control -> Control allocation
        ^                                             |
        |                                             v
Health and energy management <---------------- Actuator and sensor feedback
```

## **<u>3. Plant and Environment</u>**

The reference plant represents a quad-X eVTOL demonstrator with:

- East-North-Up world frame.
- Body X forward, Y left and Z up.
- Hamilton quaternion ordered `[w x y z]`.
- Body-to-world attitude rotation.
- Translational and rotational rigid-body dynamics.
- Rotor speed first-order dynamics and command slew limiting.
- Synthetic wind, gust and drag forces.
- Rotor-effectiveness degradation.
- Simplified ground contact.

The model is intended for software and assurance development, not aerodynamic certification.

## **<u>4. Sensor Architecture</u>**

The sensor model produces:

- IMU specific force and angular rate.
- GNSS position and velocity.
- Barometric altitude.
- Magnetic yaw.
- Effective rotor speed.
- Sampled noisy attitude reference.

Each asynchronous measurement includes timing and validity metadata. The receiving estimator is responsible for rejecting stale or invalid information.

## **<u>5. Navigation Architecture</u>**

Two estimator paths are retained.

### **<u>Operational estimator</u>**

The operational estimator uses the sampled attitude reference, IMU propagation, GNSS correction and barometric correction. It drives mission guidance and control.

### **<u>Shadow ESKF</u>**

The fifteen-state error-state Kalman filter estimates position, velocity, attitude error, gyroscope bias and accelerometer bias. It runs in shadow mode. Its outputs are recorded for qualification but cannot enter the control chain until the required native validation gates pass.

## **<u>6. Supervisory Architecture</u>**

Mission supervision is represented in MATLAB and through an independently testable Stateflow chart. Principal modes are:

- PRE_FLIGHT.
- TAKEOFF.
- MISSION.
- DEGRADED_NAV.
- DIVERT.
- LANDING.
- CONTROLLED_LANDING.
- COMPLETE.

Fault and operator conditions determine transitions. A confirmed propulsion fault or inadequate energy margin can trigger the predeclared alternate landing route.

## **<u>7. Embedded Avionics Boundary</u>**

The embedded control boundary receives a fixed 25-element input vector and returns an 18-element output vector. It owns:

- Guidance calculations.
- Quaternion flight control.
- Fault-aware control allocation.

The portable C implementation is independent of MATLAB execution and communicates with the host exclusively through the defined binary protocol.

## **<u>8. PIL/HIL Boundary</u>**

In closed-loop hardware-in-the-loop operation, the host owns:

- Environment and plant.
- Sensor models.
- Navigation estimation.
- Health and energy management.
- Mission supervision.
- Evidence recording.

The target owns guidance, flight control and allocation. Plant truth is not included in the transmitted controller vector.

## **<u>9. Evidence Architecture</u>**

Each validation gate writes a structured artifact beneath `results/`. The release report reads the internal pass state of each artifact. File existence alone is not accepted as evidence of success.

The requirement map at `requirements/verification_map.csv` connects requirement identifiers to their test and evidence paths.
