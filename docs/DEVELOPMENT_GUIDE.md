# **<u>Development and Contribution Guide</u>**

*All changes should improve engineering evidence, not only visual complexity.*

## **<u>1. Branching</u>**

Use short-lived branches:

```text
feature/<description>
fix/<description>
docs/<description>
validation/<description>
hardware/<description>
```

Protect the default branch and merge through pull requests when repository settings permit.

## **<u>2. Change Record</u>**

Every meaningful change should identify:

- Objective.
- Rationale.
- Files changed.
- Interface impact.
- Requirement impact.
- Test added or updated.
- Acceptance criterion.
- Result.
- Known limitation.
- Next dependency.

## **<u>3. MATLAB Standards</u>**

- One public function or class per file with a matching filename.
- Use descriptive names and explicit units.
- Avoid hidden base-workspace dependencies.
- Preserve deterministic random seeds for regression tests.
- Use local helper functions only when ownership remains clear.
- Do not allow plant truth into operational control.
- Treat Code Analyzer parse errors as release failures.

## **<u>4. Simulink and Stateflow Standards</u>**

- Generate binary model assets from controlled builders when possible.
- Use typed interfaces and the data dictionary.
- Assign one clear owner to each model-reference component.
- Link new components to a requirement and test.
- Do not label a pass-through stub as implemented.
- Add scenario-based Stateflow testing from fresh chart state.

## **<u>5. C Standards</u>**

- C11 source.
- Warnings treated as errors.
- No dynamic allocation in the portable controller path.
- Explicit-width integer types for protocol fields.
- Bounds checks before payload access.
- Always-active test checks; do not rely on `assert` in Release builds.
- No manually edited generated-code claims.

## **<u>6. Python Standards</u>**

- Python 3.11 or newer is recommended.
- Keep protocol constants aligned with C and MATLAB manifests.
- Use deterministic random seeds in qualification campaigns.
- Store summary evidence in JSON and avoid committing large regenerable tables.

## **<u>7. Test Expectations</u>**

A source change should add the smallest test that reproduces the failure or proves the new behaviour. Run the relevant component test first, then the complete release gate.

Minimum local checks for most pull requests:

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

## **<u>8. Documentation</u>**

Update the controlled guide rather than adding another overlapping note. Preserve the documentation style described in `docs/DOCUMENTATION_STYLE.md`.

## **<u>9. Pull Request Review</u>**

Reviewers should ask:

- Is the engineering objective clear?
- Are interfaces or assumptions changed?
- Is there a regression test?
- Does traceability remain complete?
- Is any claim stronger than the evidence?
- Does the change introduce confidential or personal data?
