# **<u>Contributing to AURORA-VX</u>**

*Contributions are welcome when they preserve the project's evidence-driven engineering approach.*

## **<u>Before Contributing</u>**

Read:

- `docs/DEVELOPMENT_GUIDE.md`.
- `docs/REQUIREMENTS_TRACEABILITY.md`.
- `docs/ASSURANCE_CASE.md`.
- `docs/CLAIM_BOUNDARIES_V2_2.md`.

## **<u>Contribution Requirements</u>**

A pull request should include:

- A clear objective and rationale.
- A description of affected interfaces and assumptions.
- A linked requirement or a justified new requirement.
- A regression test.
- Updated documentation.
- Evidence from the relevant local gates.
- No generated build products or secrets.

## **<u>Local Checks</u>**

```bash
python tools/repository_audit.py
cmake -S . -B build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build/host
ctest --test-dir build/host --output-on-failure
python -m unittest tests/python/test_hil_protocol.py
```

Where MATLAB is available:

```matlab
AURORA_VX_startup
run_vx_tests
```

## **<u>Claim Discipline</u>**

Do not describe a planned, simulated, host-qualified or generated capability as physically verified. Do not weaken requirements to make a test pass without a documented engineering rationale.
