%AURORA-VX nominal mission demonstration.
AURORA_VX_startup();
result = run_vx_reference("nominal");
disp(result.Verification.Table);
