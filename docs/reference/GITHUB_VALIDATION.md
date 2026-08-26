# **<u>Native MATLAB validation through GitHub Actions</u>**

The included workflow uses the official MATLAB Actions:

- `matlab-actions/setup-matlab@v3`
- `matlab-actions/run-build@v3`

It installs MATLAB R2025b and Simulink on a GitHub-hosted runner, starts a
virtual X display for UI rendering, runs `buildtool release`, and uploads the
complete `results/` directory.

## **<u>Use</u>**

1. Extract this project.
2. Create a public GitHub repository.
3. Commit the entire project, including `.github/workflows/`.
4. Push to GitHub.
5. Open the repository's Actions tab.
6. Select **MATLAB Release Assurance**.
7. Download the evidence artifact after the run.

Private repositories may require a MATLAB batch licensing token or a licensed
self-hosted runner, depending on the available MathWorks licensing route.
