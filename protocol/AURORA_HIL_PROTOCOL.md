# **<u>AURORA-VX HIL Protocol 1.0</u>**

**Release:** AURORA-VX 2.2.0-rc1
**Classification:** Public, synthetic, non-flight
**Byte order:** Little-endian
**Transport:** Transport-independent byte stream; initially USB CDC/UART

## **<u>Design goals</u>**

- Deterministic fixed-width control messages.
- Explicit version, sequence and simulation tick.
- Corruption detection with CRC-16/CCITT-FALSE.
- Parser recovery after noise or malformed frames.
- Target timing and deadline telemetry.
- Fault injection that is separated from nominal controller inputs.
- Identical framing for POSIX qualification and physical targets.

## **<u>Frame layout</u>**

| Offset | Bytes | Field |
|---:|---:|---|
| 0 | 2 | Synchronisation bytes `A5 5A` |
| 2 | 1 | Protocol version |
| 3 | 1 | Message ID |
| 4 | 1 | Flags |
| 5 | 1 | Reserved, transmitted as zero |
| 6 | 2 | Payload length |
| 8 | 4 | Sequence number |
| 12 | 4 | Simulation/control tick |
| 16 | N | Payload, maximum 192 bytes |
| 16+N | 2 | CRC-16/CCITT-FALSE |

The CRC covers bytes from `version` through the final payload byte. The sync
bytes and the CRC field itself are excluded.

## **<u>Message IDs</u>**

| ID | Name | Direction |
|---:|---|---|
| `0x01` | HELLO | Host → target |
| `0x02` | HELLO_ACK | Target → host |
| `0x10` | SENSOR_VECTOR | Host → target |
| `0x11` | ACTUATOR_VECTOR | Target → host |
| `0x12` | HEARTBEAT | Host → target |
| `0x13` | STATUS | Target → host |
| `0x20` | FAULT_COMMAND | Host → target |
| `0x21` | RESET | Host → target |
| `0x22` | RESET_ACK | Target → host |

## **<u>SENSOR_VECTOR payload</u>**

Twenty-five IEEE-754 float32 values in the same order as the native avionics
qualification interface:

```text
1:3   estimated position ENU [m]
4:6   estimated velocity ENU [m/s]
7:10  body-to-world quaternion [w x y z]
11:13 estimated body rates [rad/s]
14:16 current target position ENU [m]
17    mission mode code
18:21 rotor-effectiveness estimates
22:25 previous rotor-thrust commands [N]
```

## **<u>ACTUATOR_VECTOR payload</u>**

```text
18 x float32  assurance output
uint32        controller execution time [ns]
uint32        status flags
uint32        cumulative deadline misses
uint32        reset count
```

The assurance output contains velocity command, acceleration command, requested
wrench, motor-speed command and achieved-wrench residual.

## **<u>Status flags</u>**

| Bit | Meaning |
|---:|---|
| 0 | Duplicate sequence |
| 1 | Sequence gap |
| 2 | Stale or non-increasing tick |
| 3 | Control-allocation solver failure |
| 4 | Controller exceeded the declared 20 ms period |
| 5 | Reset occurred |
| 6 | Test fault active |

## **<u>Sequence policy</u>**

- A duplicate sequence does not re-execute the controller; the previous output
  is returned with the duplicate flag.
- A sequence gap is accepted but recorded.
- A stale tick does not re-execute the controller.
- Sequence and tick monitoring begins after the first valid sensor frame.

## **<u>Fault commands</u>**

The fixed payload is:

```text
uint16 fault ID
uint16 action, zero clears
uint32 value
```

Defined test faults:

- `1`: processing delay in microseconds;
- `2`: drop the next response;
- `3`: force controller reset;
- `4`: force status bits.

Fault commands are verification infrastructure. They are not part of the
operational avionics input interface.

## **<u>Claim boundary</u>**

The protocol implementation is production-style portfolio work, not a
certified aerospace data bus. It has no cryptographic authentication, redundant
physical layer or formal safety assurance. Those are explicit future work.
