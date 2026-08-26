# **<u>Control, Estimation and Health Management</u>**

*This document summarises the implemented algorithms and the limits of their present validation.*

## **<u>1. Guidance</u>**

The guidance function converts position error into a bounded velocity command and velocity error into a bounded acceleration command. Horizontal and vertical limits depend on mission mode.

Nominal mission operation allows the largest declared envelope. Degraded navigation and diversion use reduced horizontal and vertical limits. Landing and controlled landing use the lowest envelope.

The yaw command points toward the horizontal target when a meaningful horizontal error exists. Near the target, the current estimated yaw is retained.

## **<u>2. Quaternion Flight Control</u>**

The flight controller converts desired translational acceleration into roll and pitch commands while preserving a commanded yaw. The desired attitude is represented as a quaternion.

The controller calculates the attitude error through quaternion multiplication and selects the shortest rotation by enforcing a positive scalar component. The vector component is used as a small-angle attitude error for the proportional attitude loop.

Body-rate damping provides the inner stabilising action. Total thrust includes tilt compensation and physical saturation.

## **<u>3. Fault-Aware Control Allocation</u>**

The allocator maps total thrust and body moments into four rotor thrust commands. It solves a weighted regularised least-squares problem using the estimated actuator-effectiveness vector.

The regularisation term discourages unnecessary changes from the previous thrust command. Rotor commands are limited by the declared maximum thrust. The allocator reports:

- Raw and saturated thrust commands.
- Motor-speed commands.
- Achieved wrench.
- Requested-to-achieved residual.
- Effectiveness used.
- Saturation status.

The allocator is not an optimisation-toolbox dependency.

## **<u>4. Operational Navigation Estimator</u>**

The operational estimator propagates attitude using measured body rate and corrects it toward a noisy sampled attitude-reference quaternion. Position and velocity are propagated from specific force and corrected by GNSS when available. Altitude receives a barometric correction.

Navigation uncertainty decreases after accepted GNSS updates and grows during denial. The estimator declares initialising, nominal, GNSS-denied or degraded modes.

This design is intentionally conservative. It provides a stable control source while the candidate ESKF remains under qualification.

## **<u>5. Shadow Error-State Kalman Filter</u>**

The candidate ESKF uses a fifteen-element error state:

```text
Position error             3
Velocity error             3
Attitude error             3
Gyroscope bias error       3
Accelerometer bias error   3
```

The nominal state includes position, velocity, quaternion attitude and sensor biases. Prediction uses IMU measurements. GNSS position and velocity, barometric altitude and magnetic yaw are applied through innovation-gated measurement updates.

The covariance update uses a Joseph-form expression to improve numerical robustness.

The ESKF remains isolated from control because statistical performance, implementation consistency and target behaviour must all support promotion.

## **<u>6. Rotor Health Monitoring</u>**

Rotor effectiveness is estimated from commanded versus measured effective rotor speed. Monitoring is active only above a minimum command and when command rate is sufficiently settled.

The estimate is low-pass filtered. Degradation must persist for a declared confirmation period before the monitor confirms a fault and identifies the suspect rotor.

The present fault represents effective motor or ESC speed loss. It does not yet represent a propeller that maintains shaft speed while losing aerodynamic thrust.

## **<u>7. Energy Model</u>**

The energy subsystem includes:

- State of charge.
- Open-circuit voltage.
- Series resistance.
- Polarisation resistance and capacitance.
- Terminal-voltage sag.
- Propulsion and avionics power.
- Battery temperature.
- Ambient heat loss.
- Remaining-endurance estimate.

Parameters are synthetic and versioned in the configuration and parameter manifest.

## **<u>8. Numerical and Safety Limits</u>**

Declared limits include maximum tilt, body rate, rotor speed, speed envelope, acceleration envelope, battery reserve and quaternion normalisation error.

A failed limit must produce visible evidence. It must not be hidden through unrecorded retuning or a weakened requirement.
