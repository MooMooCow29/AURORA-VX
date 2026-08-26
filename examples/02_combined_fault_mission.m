%AURORA-VX GNSS-loss and rotor-degradation demonstration.
AURORA_VX_startup();
result = run_vx_reference("combined");
disp(result.FinalHealth);
disp(result.FinalMission);
disp(result.Verification.Table);
