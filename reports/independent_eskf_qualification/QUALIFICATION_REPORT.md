# **<u>Independent ESKF statistical qualification</u>**

This evidence was generated with an independent Python translation of the candidate 15-state ESKF because MATLAB was unavailable in the packaging environment. It is cross-check evidence, not native MATLAB validation.

## **<u>Campaign</u>**

- Trials: **100**
- Divergences: **0**
- Randomized initial position, velocity and attitude error
- Randomized gyro and accelerometer biases
- GNSS outages between 10 and 17 seconds
- Random 3% GNSS outlier events with 12–28 m position corruption
- Barometer, magnetometer, GNSS and IMU noise

## **<u>Results</u>**

| Metric | Mean | 95th percentile | Maximum |
|---|---:|---:|---:|
| Position RMSE | 0.840 m | 1.713 m | 5.884 m |
| Maximum GNSS-outage error | 3.003 m | 6.161 m | 9.274 m |
| Attitude RMSE | 0.416° | 0.678° | 0.829° |
| Recovery time below 2 m | 0.036 s | 0.093 s | 0.185 s |
| Mean position NEES | 3.795 | 3.401 | 127.890 |
| 3-DOF mean NIS, including outliers | 33.371 | 46.650 | 64.754 |
| GNSS outlier rejection rate | 97.28% | — | 1876 corrupted measurements |
| Nominal GNSS acceptance rate | 99.82% | — | — |

## **<u>Qualification decision</u>**

All declared independent criteria passed, including >90% outlier rejection and >95% nominal GNSS acceptance. The candidate remains gated until the included MATLAB-native campaign reproduces these results.
