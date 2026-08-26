# **<u>AURORA-VX v2.2 PIL/HIL architecture</u>**

## **<u>Desktop qualification boundary</u>**

```text
Python qualification host
        ↕ AURORA-HIL binary protocol
POSIX target process
        ├─ streaming parser
        ├─ sequence/tick monitor
        ├─ independently compiled float32 avionics
        ├─ execution timer
        └─ status and deadline telemetry
```

This is a compiled-controller surrogate. The process has a separate address
space and cannot call the Python or MATLAB reference. It proves the interface,
protocol, controller transfer and fault-injection architecture.

## **<u>Physical PIL boundary</u>**

```text
MATLAB qualification vectors
        ↕ USB serial, AURORA-HIL protocol
STM32-class target
        ├─ portable avionics C
        ├─ hardware timer
        ├─ UART/USB transport
        ├─ watchdog
        └─ memory/resource instrumentation
```

## **<u>Closed-loop HIL boundary</u>**

```text
MATLAB host                         Physical target
───────────                         ───────────────
Environment                         Guidance
6DOF plant           sensor vector  Flight control
Sensor models        ─────────────►  Control allocation
State estimation                    Timing/status
Health management    ◄─────────────  Motor-speed command
Energy model
Mission manager
Evidence recorder
```

The controller never receives plant truth. The 25-element target vector is
formed from estimated state, mission target, mode, health estimate and previous
actuator command.

## **<u>Physical fault panel</u>**

The Arduino panel is independent support equipment. It sends operator events to
the host, which translates them into controlled test actions. It is not in the
flight-control data path.

## **<u>Evidence chain</u>**

```text
Requirement
   ↓
Protocol/interface definition
   ↓
C/MATLAB/Python implementation
   ↓
Unit and fuzz tests
   ↓
5,000-vector compiled comparison
   ↓
Physical serial PIL
   ↓
Closed-loop physical HIL
   ↓
Release report and configuration identity
```
