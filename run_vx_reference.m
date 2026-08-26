function result = run_vx_reference(scenarioName)
%RUN_VX_REFERENCE Execute the AURORA-VX reference simulation headlessly.
if nargin < 1
    scenarioName = "combined";
end
AURORA_VX_startup();
configuration = vxDefaultConfiguration(scenarioName);
configuration.runtime.realTimeFactor = 0;
result = vxSimulateMission(configuration);
disp(result.Verification.Table);
evidenceFolder = vxExportEvidence(result);
fprintf('\nEvidence exported to:\n%s\n',evidenceFolder);
end
