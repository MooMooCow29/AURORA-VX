# **<u>Operating the Project</u>**

*This guide describes the recommended execution sequence from reference simulation to physical-target promotion.*

## **<u>1. Start the Project</u>**

```matlab
cd('path/to/AURORA-VX')
AURORA_VX_startup
```

The command adds the source, test, model, validation and host directories to the MATLAB path.

## **<u>2. Run Reference Missions</u>**

Run the nominal mission first:

```matlab
nominal = run_vx_reference("nominal");
```

Then run the main combined-fault demonstration:

```matlab
combined = run_vx_reference("combined");
```

Additional scenarios are:

```matlab
gnss = run_vx_reference("gnss");
rotor = run_vx_reference("rotor");
energy = run_vx_reference("energy");
```

The `energy` scenario is retained as an experimental development scenario and is not the primary public release gate.

## **<u>3. Inspect Results</u>**

```matlab
combined.MissionComplete
combined.FinalMission
combined.FinalHealth
combined.FinalEnergy
combined.Verification.Table
```

Evidence is exported into timestamped directories beneath `results/`. Typical outputs include:

- Telemetry CSV.
- Event log CSV.
- Verification CSV.
- Configuration manifest JSON.
- MATLAB result file.
- Text verification summary.

## **<u>4. Run the MATLAB Tests</u>**

```matlab
summary = run_vx_tests;
```

The suite includes unit, integration, system, native-model, Stateflow and protocol tests when the required products are available.

Do not suppress a failed or incomplete test. Capture the full identifier, stack and line number before applying a correction.

## **<u>5. Launch the Engineering Console</u>**

```matlab
app = run_vx_console;
```

Recommended demonstration sequence:

1. Select `Combined`.
2. Select `6x` simulation speed.
3. Press `START`.
4. Observe GNSS loss and estimator uncertainty.
5. Observe rotor-effectiveness detection.
6. Observe transition into diversion.
7. Observe the alternate landing.
8. Review the verification table.
9. Export evidence.

Manual controls are available for GNSS interruption, rotor fault injection, pause and controlled landing.

## **<u>6. Generate MATLAB and Simulink Assets</u>**

```matlab
assetReport = build_AURORA_VX_assets;
```

The builders create release-compatible MATLAB Project metadata, the Simulink data dictionary, typed buses, model-reference boundaries and the top-level architecture.

Binary MathWorks files are generated on the local installation rather than stored as authoritative source.

## **<u>7. Run the Desktop Assurance Pipeline</u>**

```matlab
buildtool release
```

The build plan runs the following gates in dependency order:

- Syntax analysis.
- MATLAB tests.
- UI rendering.
- Simulink model generation and update.
- ESKF Monte Carlo campaign.
- Reference MIL comparison.
- Requirements traceability.
- Randomized fault campaign.
- Native Simulink model validation.
- Stateflow scenarios.
- Independent native MIL comparison.
- Structural coverage.
- Embedded C generation.
- Normal-versus-SIL comparison.
- Host execution budget.
- HIL protocol validation.
- POSIX compiled-controller qualification.
- Hardware readiness.
- Release report generation.

The final report is written to:

```text
results/release_report/AURORA_VX_release_report.html
```

## **<u>8. Run Portable PIL Qualification</u>**

On Linux or WSL2:

```bash
python host/python/run_posix_pil_qualification.py --root . --samples 5000
```

The campaign uses the production binary frame format and exercises controller equivalence, CRC rejection, parser recovery, sequence anomalies, stale ticks, response loss, artificial deadline overrun, reset acknowledgement and deterministic recovery.

## **<u>9. View Compiled Evidence</u>**

```matlab
app = AuroraHilEvidenceViewer;
```

The viewer reads the stored public qualification summary and plots numerical residuals, protocol status and execution-time evidence.

## **<u>10. Physical Promotion</u>**

After the STM32 target is integrated:

```matlab
pil = vxRunSerialPILQualification("COM5",5000);
hil = vxRunClosedLoopHardwareHIL("COM5","combined");
```

Set the port and execute the final promotion gate:

```matlab
setenv("AURORA_HIL_PORT","COM5");
buildtool hardwareRelease
```

Physical hardware evidence is mandatory before any STM32 PIL or closed-loop HIL claim is made.
