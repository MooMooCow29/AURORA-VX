# **<u>Independent numerical cross-check</u>**

The MATLAB files could not be executed during packaging. To avoid relying only
on static review, the main operational equations were independently translated
into Python and exercised with the same nominal values.

This was not a line-for-line interpreter and is not a substitute for MATLAB
execution. Its purpose was to expose conceptual and sign errors before release.

## **<u>Cross-check results</u>**

| Scenario | Outcome | Key result |
|---|---|---|
| Nominal | Safe landing | Completed at approximately 131.0 s |
| GNSS denial | Safe landing | Maximum operational position error about 3.04 m |
| Rotor degradation | Diverted and landed | Rotor 3 isolated in about 0.72 s |
| Combined | Diverted and landed | Rotor 3 isolated in about 0.83 s |
| Combined energy | Reserve retained | Final SOC about 85.6% |

## **<u>Defects found and corrected</u>**

### **<u>1. Experimental EKF instability</u>**

The first reference design used the raw-IMU error-state EKF directly for
control. The independent translation showed that it was not sufficiently
validated and could drive the vehicle incorrectly.

Correction:

- the EKF now runs in shadow mode;
- its states and covariance are logged;
- it cannot enter guidance or control;
- an operational estimator uses a noisy sampled AHRS attitude reference plus
  GNSS and barometric corrections.

This is not an attempt to hide the EKF. It creates a safe comparison path for
future validation.

### **<u>2. Unobservable propulsion fault</u>**

The first rotor fault reduced thrust while leaving reported RPM unchanged. An
RPM-ratio monitor could not detect that fault.

Correction:

- the current fault represents a motor/ESC effective-speed degradation;
- effective rotor speed decreases consistently with thrust effectiveness;
- the sensor model reports the reduced speed;
- the limitation is documented.

A later release should add current, acceleration and wrench residuals so propeller
damage can be detected even when shaft RPM is unchanged.

### **<u>3. Pre-flight actuation</u>**

The first v1.1 loop calculated take-off control commands during PRE_FLIGHT.

Correction:

- motor commands are forced to zero in PRE_FLIGHT;
- the allocator state remains deterministic;
- take-off begins only after the pre-flight duration.

## **<u>Interpretation</u>**

The cross-check increases confidence in the architecture but does not prove
that the supplied MATLAB files are free from release-specific syntax or API
errors. `run_vx_tests` remains the mandatory first action.
