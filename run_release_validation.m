function release = run_release_validation()
%RUN_RELEASE_VALIDATION Execute the AURORA-VX v2.2 desktop release gates.
projectRoot=AURORA_VX_startup();
release=struct;
release.StartedAt=datetime('now');
release.ProjectRoot=projectRoot;
release.MATLABRelease=version('-release');
products=ver; release.Products=string({products.Name});
release.Syntax=vxSyntaxGate();
release.Tests=vxTestGate();
release.UI=vxRenderUISnapshot();
release.Simulink=vxValidateSimulinkBuilders();
release.ESKF=vxRunESKFMonteCarlo(100);
release.MIL=vxRunMILComparison();
release.Traceability=vxTraceabilityAudit();
release.FaultCampaign=vxRunFaultCampaign(40);
release.NativeModels=vxValidateNativeAvionicsModels();
release.Stateflow=vxValidateStateflowSupervisor();
release.NativeMIL=vxRunNativeMILComparison();
release.Coverage=vxRunCoverageGate();
release.CodeGeneration=vxCodeGenerationGate();
release.SIL=vxRunSILComparison();
release.Timing=vxExecutionBudgetGate();
release.Protocol=vxHilProtocolGate();
release.PosixPIL=vxPosixPILGate(5000);
release.HardwareReadiness=vxHardwareReadinessGate();
release.Report=vxGenerateReleaseReport();
release.CompletedAt=datetime('now');
save(fullfile(projectRoot,'results','release_validation.mat'),'release','-v7.3');
end
