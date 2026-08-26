# **<u>Processor-in-the-Loop and Hardware-in-the-Loop Guide</u>**

*This guide defines the transport, host, target and evidence process for compiled and physical controller qualification.*

## **<u>1. Purpose</u>**

PIL verifies that an independently compiled controller produces acceptable outputs through the production communication boundary. HIL extends the test by placing that controller inside the closed-loop simulated vehicle.

The project separates:

- POSIX compiled-controller qualification.
- Physical STM32 processor-in-the-loop.
- Closed-loop physical hardware-in-the-loop.

A passing POSIX target is not described as physical PIL.

## **<u>2. Protocol Structure</u>**

Every binary frame contains:

- Synchronisation bytes.
- Protocol version.
- Message identifier.
- Flags.
- Payload length.
- Sequence number.
- Simulation or control tick.
- Payload.
- CRC-16/CCITT-FALSE.

Supported message types include handshake, sensor vector, actuator vector, heartbeat, status, fault command and reset.

The complete byte-level specification is in `protocol/AURORA_HIL_PROTOCOL.md`.

## **<u>3. Fault Containment</u>**

The parser and target monitor:

- CRC corruption.
- Arbitrary stream noise.
- Duplicate sequence numbers.
- Sequence gaps.
- Stale ticks.
- Intentional response loss.
- Artificial processing delay.
- Reset and recovery.

A malformed frame is rejected. The stream parser must recover and accept a later valid frame without a process restart.

## **<u>4. Portable POSIX Target</u>**

Build and test on Linux or WSL2:

```bash
cmake -S . -B build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build/host
ctest --test-dir build/host --output-on-failure
python host/python/run_posix_pil_qualification.py --root . --samples 5000
```

The Python host launches the controller as a separate process and communicates only through encoded frames.

## **<u>5. MATLAB Serial Link</u>**

The MATLAB host uses:

```matlab
link = AuroraHilLink("COM5",921600);
```

The `AuroraHilParser` accepts a byte stream, searches for synchronisation, validates length and CRC, and produces complete frames.

## **<u>6. Physical STM32 Integration</u>**

The recommended target is an STM32 Nucleo-F446RE. Integrate the portable files:

```text
firmware/common/aurora_protocol.c
firmware/common/aurora_avionics.c
firmware/common/aurora_target.c
```

Implement the functions declared in:

```text
firmware/targets/stm32_nucleo_f446re/aurora_stm32_port.h
```

The target integration must provide UART input/output, monotonic timing, controlled delay injection, watchdog service, reset-cause reporting and stack high-water measurement.

Do not write human-readable debug messages to the binary controller UART.

## **<u>7. Physical PIL</u>**

```matlab
pil = vxRunSerialPILQualification("COM5",5000);
```

The gate must store:

- Firmware identity.
- Build checksum.
- Numerical comparison results.
- Execution-time distribution.
- Deadline status.
- Reset count.
- Stack, flash and RAM evidence where available.

## **<u>8. Closed-Loop Physical HIL</u>**

```matlab
hil = vxRunClosedLoopHardwareHIL("COM5","combined");
```

The host executes plant, environment, sensors, estimators, health, energy and mission supervision. The target executes guidance, control and allocation.

No motors, propellers or physical aircraft are required or permitted for this portfolio test.

## **<u>9. Arduino Fault Panel</u>**

The optional Arduino Uno acts as test-support equipment. It provides physical controls for GNSS interruption, rotor degradation, target reset and controlled landing, plus nominal, caution and fault annunciation.

It is not part of the controller and must not be presented as flight hardware.

## **<u>10. Hardware Promotion</u>**

```matlab
setenv("AURORA_HIL_PORT","COM5");
buildtool hardwareRelease
```

The physical promotion report passes only when the desktop gate, physical PIL and closed-loop HIL have all produced passing evidence.
