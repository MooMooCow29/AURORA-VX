# **<u>Execution and repair protocol</u>**

Run first:

```matlab
AURORA_VX_startup
summary = run_vx_tests
```

Then:

```matlab
nominal = run_vx_reference("nominal")
combined = run_vx_reference("combined")
```

Capture for any failure:

- MATLAB release;
- `ver` output;
- complete error;
- file and line number;
- exact command;
- generated evidence folder.

Repair the smallest failing unit and add a regression test. Do not loosen a
requirement merely to make the dashboard green.
