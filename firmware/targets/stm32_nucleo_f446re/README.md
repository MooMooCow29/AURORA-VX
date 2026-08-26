# **<u>STM32 Nucleo-F446RE integration target</u>**

This folder defines the physical processor boundary for AURORA-VX v2.2.
The common protocol and avionics sources are portable C11 and are already
compiled and qualified on the POSIX surrogate. The board-specific UART, clock,
watchdog and timing functions must be integrated using STM32CubeIDE or an
equivalent toolchain.

## **<u>Recommended target</u>**

- STM32 Nucleo-F446RE
- Cortex-M4F at 180 MHz
- USB virtual COM port or external USB-UART initially
- Hardware timer with at least microsecond resolution
- Independent watchdog enabled during HIL tests

## **<u>Required common sources</u>**

```text
firmware/common/aurora_protocol.c
firmware/common/aurora_avionics.c
firmware/common/aurora_target.c
```

## **<u>Board responsibilities</u>**

1. Configure the selected UART at 921600 baud, 8-N-1.
2. Feed every received byte into `aurora_parser_push`.
3. Call `aurora_target_handle_frame` for complete frames.
4. Transmit encoded responses without inserting text into the binary stream.
5. Implement monotonic execution timing using a hardware timer or DWT cycle
   counter.
6. Feed the watchdog only after a valid scheduler iteration.
7. Record reset cause and expose it in status telemetry.
8. Measure stack high-water mark and final flash/RAM use.

## **<u>Acceptance evidence still required</u>**

The POSIX qualification is not physical PIL. Promotion to microcontroller PIL
requires:

- cross-compiled firmware checksum;
- compiler and optimization identity;
- 5,000-vector target equivalence;
- execution P50/P95/P99/maximum;
- deadline-miss count;
- flash and RAM measurements;
- stack high-water mark;
- reset and link-loss recovery;
- closed-loop MATLAB plant session.

Do not describe this target as completed until those artifacts exist.
