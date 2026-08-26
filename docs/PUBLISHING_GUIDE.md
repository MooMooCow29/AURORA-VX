# **<u>GitHub Publishing Guide</u>**

*This folder has been prepared as the current public source release. Do not add the original project ZIP or nested historical release folders to Git history.*

## **<u>1. Final Local Audit</u>**

From the repository root:

```bash
python tools/repository_audit.py
```

Review the output for generated files, secrets, personal paths and broken documentation links.

## **<u>2. Initialise Git</u>**

```bash
git init
git branch -M main
git add .
git status
git commit -m "Release AURORA-VX v2.2.0-rc1"
```

## **<u>3. Connect the Remote</u>**

```bash
git remote add origin <your-repository-url>
git push -u origin main
```

## **<u>4. Create the Release Tag</u>**

```bash
git tag -a v2.2.0-rc1 -m "AURORA-VX v2.2.0-rc1"
git push origin v2.2.0-rc1
```

Create a GitHub Release from that tag. Attach a generated source ZIP only to the Release page; do not commit ZIP archives to the repository.

## **<u>5. Recommended Repository Settings</u>**

- Make the repository public only after the secret scan passes.
- Enable branch protection for `main`.
- Require pull requests where practical.
- Enable Dependabot alerts.
- Enable GitHub secret scanning where available.
- Keep Actions permissions read-only unless a workflow explicitly requires more.

## **<u>6. Suggested Repository Description</u>**

```text
MATLAB/Simulink eVTOL digital twin with fault-tolerant control, embedded C,
PIL/HIL communications, requirements traceability and automated assurance.
```

Suggested topics:

```text
matlab simulink control-systems digital-twin embedded-systems state-estimation
stateflow hardware-in-the-loop processor-in-the-loop model-based-design evtol
```

## **<u>7. Release Notes</u>**

The release should state:

- 5,000 compiled qualification vectors.
- Nine protocol fault tests.
- Sanitizer campaign passed.
- Thirty-three implemented requirements mapped to evidence.
- Licensed MATLAB execution remains environment-dependent.
- STM32 PIL and closed-loop physical HIL remain planned.
