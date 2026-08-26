# **<u>Troubleshooting</u>**

*Resolve the smallest failing layer before changing several components at once.*

## **<u>MATLAB Cannot Find a Function</u>**

```matlab
restoredefaultpath
rehash toolboxcache
cd('path/to/AURORA-VX')
AURORA_VX_startup
```

Confirm that `pwd` is the repository root.

## **<u>Simulink Product Is Unavailable</u>**

The MATLAB reference can run without Simulink. Model generation, MIL, SIL, Stateflow and coverage require the corresponding products. Use a university installation or an entitled GitHub Actions runner.

## **<u>Embedded Coder Is Unavailable</u>**

The `codegen`, `sil` and timing-proxy gates require Embedded Coder. Do not treat their absence as proof that the MATLAB reference is defective.

## **<u>UI Does Not Render</u>**

```matlab
close all force
clear classes
app = run_vx_console;
```

A graphical MATLAB session or virtual display is required for automated image export.

## **<u>Model Is Locked or Already Loaded</u>**

```matlab
bdclose('all')
clear classes
rehash toolboxcache
AURORA_VX_startup
```

## **<u>CMake Cannot Find Ninja</u>**

Install it:

```bash
sudo apt install ninja-build
```

Or use another CMake generator and document the change.

## **<u>POSIX Qualification Fails on Windows</u>**

Run the target in WSL2 or Linux. The POSIX test uses Unix process and stream behaviour.

## **<u>Python Cannot Import NumPy</u>**

```bash
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
```

## **<u>Protocol CRC Failure</u>**

Check:

- Protocol version.
- Payload length.
- Byte order.
- CRC coverage range.
- Serial contamination by debug text.
- MATLAB, Python and C protocol constants.

## **<u>Serial Target Does Not Respond</u>**

Check the port, baud rate, cable, target reset state, UART pins and whether another program owns the port. The default link is 921600 baud, 8 data bits, no parity and 1 stop bit.

## **<u>Physical Target Misses Deadlines</u>**

Store the execution-time distribution before optimisation. Check clock configuration, floating-point unit settings, compiler optimisation, interrupt load, transport blocking and artificial delay flags.

Do not describe average timing as worst-case execution time.

## **<u>Release Report Shows Pending Hardware</u>**

This is correct until physical serial PIL and closed-loop HIL artifacts exist. Do not fabricate or copy host evidence into those locations.
