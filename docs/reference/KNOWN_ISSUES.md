# **<u>Known issues and restrictions — v2.2</u>**

## **<u>Physical target evidence pending</u>**

No STM32 target was available during packaging. Physical PIL, target timing,
flash/RAM, stack high-water and closed-loop HIL are pending.

## **<u>Serial transport variability</u>**

USB serial latency can vary by operating system and driver. Host round-trip
time must not be treated as controller WCET. Target execution telemetry is the
relevant processor measurement.

## **<u>Float32 clamp-boundary sensitivity</u>**

Near a zero-thrust clamp, tiny float32 solve differences can produce less than
1 rad/s motor-speed difference while the double-precision reference reports
exact zero. Qualification therefore uses channel-specific absolute tolerances
instead of a misleading relative error near zero.

## **<u>Current fault model</u>**

The rotor-effectiveness fault remains an effective motor/ESC speed loss. It is
not yet a propeller-aerodynamic fault with normal shaft RPM.

## **<u>Protocol security</u>**

AURORA-HIL has error detection but no authentication or encryption. It is a
laboratory test protocol, not a secured operational data link.

## **<u>MATLAB native execution</u>**

MathWorks products were unavailable during packaging. The desktop MATLAB gates
remain automated but must be run on MATLAB R2025b.
