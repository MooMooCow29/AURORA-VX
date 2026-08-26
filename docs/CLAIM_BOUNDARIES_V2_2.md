# **<u>v2.2 claim boundaries</u>**

## **<u>Defensible now</u>**

- A versioned CRC-protected HIL protocol was implemented in C, Python and MATLAB.
- The C parser passed release-mode unit tests and randomized byte-stream fuzzing.
- An independent float32 C avionics implementation was compiled with strict
  warnings and executed in a separate process.
- Five thousand qualification vectors were exchanged through the final binary
  protocol.
- Duplicate, sequence-gap, stale-tick, corruption, response-loss, overload and
  reset behaviours were tested.
- Execution and host round-trip distributions were recorded.
- MATLAB serial-PIL and closed-loop HIL entry points are included.

## **<u>Not defensible yet</u>**

- “The controller has passed STM32 PIL.”
- “The project has completed physical HIL.”
- “The host-process timing is target WCET.”
- “The common C is generated production code.”
- “The protocol is safety-certified.”
- “The design is flight ready.”

## **<u>Promotion evidence required</u>**

A physical PIL claim requires:

- target and compiler identity;
- firmware checksum;
- 5,000-vector target results;
- execution-time distribution;
- deadline count;
- flash/RAM and stack evidence;
- reset-cause telemetry.

A physical HIL claim additionally requires:

- closed-loop mission completion;
- link-loss and corruption containment;
- controller-reset recovery;
- stored synchronized host/target logs;
- configuration and calibration manifest.
