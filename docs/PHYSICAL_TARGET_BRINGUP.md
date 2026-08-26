# **<u>Physical target bring-up procedure</u>**

## **<u>Stage 1 — Build common controller on host</u>**

```bash
cmake -S . -B build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build/host
ctest --test-dir build/host --output-on-failure
```

No board integration should begin while the common tests fail.

## **<u>Stage 2 — Create STM32Cube project</u>**

1. Select Nucleo-F446RE or the actual target board.
2. Configure system clock and FPU.
3. Configure UART or USB CDC.
4. Configure a monotonic hardware timer.
5. Enable the independent watchdog.
6. Add the three common C modules.
7. Implement the functions declared by `aurora_stm32_port.h`.
8. Keep diagnostic text off the binary controller port.

## **<u>Stage 3 — Link smoke test</u>**

1. Power the board.
2. Send HELLO.
3. Confirm protocol version, build ID, firmware version and period.
4. Send HEARTBEAT at least 1,000 times.
5. Verify zero CRC/parser faults and no unexpected reset.

## **<u>Stage 4 — Physical PIL</u>**

```matlab
report = vxRunSerialPILQualification("COM5",5000);
```

Acceptance:

- all per-channel tolerances pass;
- no solver failure;
- no deadline miss;
- sequence and tick remain monotonic;
- execution-time evidence stored;
- firmware identity recorded.

## **<u>Stage 5 — Fault tests</u>**

Perform one fault at a time:

- corrupted frame;
- dropped frame;
- duplicate frame;
- stale tick;
- delayed processing;
- reset;
- temporary link loss.

Record both host and target observations.

## **<u>Stage 6 — Closed-loop HIL</u>**

```matlab
result = vxRunClosedLoopHardwareHIL("COM5","combined");
```

Do not connect motors or a physical aircraft. The target is tested against the
simulated plant only.

## **<u>Stage 7 — Release promotion</u>**

```matlab
buildtool hardwareRelease
```

Archive:

- release report;
- firmware binary and checksum;
- compiler map file;
- flash/RAM use;
- stack high-water mark;
- synchronized telemetry;
- photographs and wiring record;
- known anomalies.
