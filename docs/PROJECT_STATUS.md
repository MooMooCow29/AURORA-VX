# **<u>Project Status</u>**

*Status date: 26 July 2026.*

## **<u>Release</u>**

Current public release: `v2.2.0-rc1`.

## **<u>Implemented</u>**

- MATLAB reference plant, sensing, navigation, control, health, mission and energy functions.
- Engineering console and evidence viewer.
- MATLAB unit, integration and system tests.
- Programmatic Simulink architecture and native avionics builders.
- Stateflow mission-supervisor builder.
- MIL, SIL, coverage, syntax, timing and traceability gates.
- Portable C11 control implementation.
- Binary PIL/HIL protocol in C, Python and MATLAB.
- POSIX target and 5,000-vector qualification campaign.
- Protocol corruption, loss, delay, sequence, stale-tick and reset tests.
- STM32 target integration boundary.
- Arduino Uno fault-panel firmware.

## **<u>Qualified in Included Public Evidence</u>**

- Portable C Release build.
- C unit tests.
- Python protocol tests.
- 5,000-vector compiled-controller comparison.
- Nine protocol/fault tests.
- Address and undefined-behaviour sanitizer campaigns.
- Static source and traceability audit.

## **<u>Pending Licensed MATLAB Execution</u>**

- Code Analyzer parsing on the target release.
- Full MATLAB test execution.
- UI rendering on the target release.
- Simulink builder execution and compile/update.
- MATLAB-native ESKF qualification.
- Native MIL and SIL evidence.
- Coverage and code-generation evidence.

The automated source for these gates is included.

## **<u>Planned Physical Evidence</u>**

- 5,000-vector STM32 PIL.
- Target execution-time distribution.
- Flash, RAM and stack usage.
- Watchdog and reset-cause evidence.
- Closed-loop combined-mission HIL.

## **<u>Release Boundary</u>**

The repository remains a release candidate until the mandatory licensed MATLAB gates pass. Physical claims remain pending until the physical requirements are satisfied.
