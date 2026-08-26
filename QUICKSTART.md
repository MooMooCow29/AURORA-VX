# **<u>Quick Start</u>**

*Use this guide for the shortest path from a fresh clone to a working demonstration.*

## **<u>1. Clone and Enter the Repository</u>**

```bash
git clone <your-repository-url>
cd AURORA-VX
```

## **<u>2. Run the MATLAB Reference</u>**

```matlab
AURORA_VX_startup
nominal = run_vx_reference("nominal");
combined = run_vx_reference("combined");
summary = run_vx_tests;
app = run_vx_console;
```

## **<u>3. Build the Portable Controller</u>**

On Linux or WSL2:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
cmake -S . -B build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build/host
ctest --test-dir build/host --output-on-failure
python host/python/run_posix_pil_qualification.py --root . --samples 5000
```

## **<u>4. Run the Full Desktop Assurance Gate</u>**

```matlab
AURORA_VX_startup
buildtool release
```

*This stage requires MATLAB R2025b, Simulink, Stateflow, Embedded Coder and Simulink Coverage.*

## **<u>5. Read the Full Guide</u>**

See [docs/INSTALLATION.md](docs/INSTALLATION.md) and [docs/USER_GUIDE.md](docs/USER_GUIDE.md).
