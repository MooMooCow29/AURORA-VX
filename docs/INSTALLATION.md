# **<u>Installation and Environment Setup</u>**

*This guide defines the supported host environments and the exact order in which dependencies should be installed.*

## **<u>1. Supported Operating Environments</u>**

AURORA-VX is divided into components with different host requirements.

| Component | Recommended environment |
|---|---|
| MATLAB reference simulation | Windows, Linux or macOS with MATLAB R2025b |
| Simulink and Stateflow assurance | Linux or Windows with the required MathWorks products |
| Portable C target | Linux or WSL2 with GCC or Clang, CMake and Ninja |
| POSIX PIL qualification | Linux or WSL2 |
| GitHub Actions | Ubuntu runner with MathWorks entitlement |
| Physical STM32 PIL/HIL | Windows or Linux host with serial access and STM32 development tools |

The POSIX target uses process pipes and Unix-style stream handling. Native Windows users should run that component through WSL2 or the included GitHub Actions workflow.

## **<u>2. MATLAB Requirements</u>**

The core reference requires MATLAB. The complete assurance pipeline is designed for MATLAB R2025b with:

- Simulink.
- Stateflow.
- Embedded Coder.
- Simulink Coverage.

Check the installed products:

```matlab
ver
license('test','Simulink')
license('test','Stateflow')
license('test','RTW_Embedded_Coder')
license('test','Simulink_Coverage')
```

A returned value of `1` indicates that the corresponding licence is available.

Simscape Electrical is not required by the current project.

## **<u>3. Clone the Repository</u>**

```bash
git clone <your-repository-url>
cd AURORA-VX
```

Use a short path without unusual characters. On Windows, a suitable location is:

```text
C:\Engineering\AURORA-VX
```

Do not execute MATLAB files directly from a compressed archive.

## **<u>4. Initialise MATLAB</u>**

Start a clean MATLAB session:

```matlab
restoredefaultpath
rehash toolboxcache
cd('C:\Engineering\AURORA-VX')
projectRoot = AURORA_VX_startup;
```

The start-up function adds only project-controlled paths and prints the release identity and safety boundary.

## **<u>5. Linux or WSL2 Dependencies</u>**

Install WSL2 Ubuntu on Windows when required:

```powershell
wsl --install -d Ubuntu
```

Inside Ubuntu:

```bash
sudo apt update
sudo apt install -y build-essential cmake ninja-build python3 python3-venv
```

Create the local Python environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements-dev.txt
```

Confirm the toolchain:

```bash
python --version
cmake --version
ninja --version
gcc --version
```

## **<u>6. Build the Portable C Target</u>**

```bash
cmake -S . -B build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build/host
ctest --test-dir build/host --output-on-failure
```

The build produces:

- `aurora_posix_target`.
- `aurora_protocol_tests`.
- `aurora_controller_tests`.

The build enables C11 and treats GCC or Clang warnings as errors.

## **<u>7. Optional Sanitizer Build</u>**

```bash
cmake -S . -B build/sanitized -G Ninja \
  -DCMAKE_BUILD_TYPE=Debug \
  -DAURORA_ENABLE_SANITIZERS=ON
cmake --build build/sanitized
ctest --test-dir build/sanitized --output-on-failure
```

The sanitizer configuration enables address and undefined-behaviour instrumentation.

## **<u>8. GitHub Actions</u>**

The workflow at `.github/workflows/matlab-validation.yml` performs portable C qualification and the MATLAB release gate. MATLAB Actions require a valid MathWorks entitlement for the repository or account.

The workflow is intentionally fail-closed. Missing evidence does not count as a passing release.

## **<u>9. Physical Hardware Dependencies</u>**

The recommended controller target is an STM32 Nucleo-F446RE. The physical stage additionally requires:

- STM32CubeIDE or an equivalent ARM build environment.
- A data-capable USB cable.
- A stable serial connection.
- Optional Arduino Uno fault panel.
- No motors or propellers.

Read [PIL_HIL_GUIDE.md](PIL_HIL_GUIDE.md) before connecting hardware.
