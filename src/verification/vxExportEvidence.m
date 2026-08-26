function evidenceFolder = vxExportEvidence(result,outputRoot)
%VXEXPORTEVIDENCE Export machine-readable and human-readable evidence.

if nargin<2
    projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    outputRoot=fullfile(projectRoot,'results');
end
timestamp=char(datetime('now','Format','yyyyMMdd_HHmmss'));
evidenceFolder=fullfile(outputRoot,"VX_"+result.Configuration.meta.configurationId+"_"+timestamp);
if ~exist(evidenceFolder,'dir'), mkdir(evidenceFolder); end

log=result.Log;
telemetry=table(log.time,log.truePosition(:,1),log.truePosition(:,2),log.truePosition(:,3),...
    log.estimatedPosition(:,1),log.estimatedPosition(:,2),log.estimatedPosition(:,3),...
    log.trueVelocity(:,1),log.trueVelocity(:,2),log.trueVelocity(:,3),...
    log.estimatedVelocity(:,1),log.estimatedVelocity(:,2),log.estimatedVelocity(:,3),...
    log.soc,log.voltage,log.current,log.temperature,log.uncertainty,log.gnssValid,...
    log.mode,log.navigationMode,log.rotorEffectivenessEstimate(:,1),...
    log.rotorEffectivenessEstimate(:,2),log.rotorEffectivenessEstimate(:,3),...
    log.rotorEffectivenessEstimate(:,4),log.rotorEffectivenessTruth(:,1),...
    log.rotorEffectivenessTruth(:,2),log.rotorEffectivenessTruth(:,3),...
    log.rotorEffectivenessTruth(:,4),log.quaternionNorm,log.covarianceTrace, ...
    log.shadowEstimatedPosition(:,1),log.shadowEstimatedPosition(:,2), ...
    log.shadowEstimatedPosition(:,3),log.shadowUncertainty,...
    'VariableNames',{'Time_s','TrueEast_m','TrueNorth_m','TrueAltitude_m',...
    'EstimatedEast_m','EstimatedNorth_m','EstimatedAltitude_m',...
    'TrueVelocityEast_mps','TrueVelocityNorth_mps','TrueVelocityUp_mps',...
    'EstimatedVelocityEast_mps','EstimatedVelocityNorth_mps','EstimatedVelocityUp_mps',...
    'SOC','BusVoltage_V','Current_A','BatteryTemperature_C','PositionUncertainty_m',...
    'GNSSValid','MissionMode','NavigationMode','Rotor1Estimate','Rotor2Estimate',...
    'Rotor3Estimate','Rotor4Estimate','Rotor1Truth','Rotor2Truth','Rotor3Truth',...
    'Rotor4Truth','QuaternionNorm','ShadowCovarianceTrace', ...
    'ShadowEstimatedEast_m','ShadowEstimatedNorth_m', ...
    'ShadowEstimatedAltitude_m','ShadowPositionUncertainty_m'});
writetable(telemetry,fullfile(evidenceFolder,'telemetry.csv'));
writetable(result.Verification.Table,fullfile(evidenceFolder,'verification.csv'));

if isempty(result.Events), eventTable=table(); else, eventTable=struct2table(result.Events); end
writetable(eventTable,fullfile(evidenceFolder,'event_log.csv'));

manifest=struct;
manifest.Project=result.Configuration.meta.project;
manifest.Version=result.Configuration.meta.version;
manifest.ConfigurationId=result.Configuration.meta.configurationId;
manifest.MissionId=result.Configuration.meta.missionId;
manifest.Scenario=result.Configuration.meta.scenario;
manifest.Classification=result.Configuration.meta.classification;
manifest.GeneratedAt=string(result.GeneratedAt);
manifest.MissionComplete=result.MissionComplete;
manifest.RequirementsPassed=result.Verification.PassCount;
manifest.RequirementsTotal=result.Verification.TotalCount;
manifest.MATLABRelease=version('-release');
manifest.Platform=computer;
manifest.RandomSeed=result.Configuration.runtime.randomSeed;

fid=fopen(fullfile(evidenceFolder,'configuration_manifest.json'),'w');
cleanup=onCleanup(@()fclose(fid));
fprintf(fid,'%s',jsonencode(manifest,'PrettyPrint',true));

save(fullfile(evidenceFolder,'mission_result.mat'),'result','-v7.3');

fid2=fopen(fullfile(evidenceFolder,'verification_summary.txt'),'w');
cleanup2=onCleanup(@()fclose(fid2));
fprintf(fid2,'AURORA-VX VERIFICATION SUMMARY\n');
fprintf(fid2,'Version: %s\n',result.Configuration.meta.version);
fprintf(fid2,'Configuration: %s\n',result.Configuration.meta.configurationId);
fprintf(fid2,'Scenario: %s\n',result.Configuration.meta.scenario);
fprintf(fid2,'Requirements passed: %d / %d\n',result.Verification.PassCount,result.Verification.TotalCount);
fprintf(fid2,'Mission complete: %s\n',string(result.MissionComplete));
fprintf(fid2,'Final SOC: %.2f %%\n',100*result.Verification.FinalSOC);
fprintf(fid2,'GNSS denied maximum error: %.4f m\n',result.Verification.MaximumDeniedError);
fprintf(fid2,'Rotor detection latency: %.4f s\n',result.Verification.RotorDetectionLatency);
fprintf(fid2,'Quaternion norm error: %.3e\n',result.Verification.QuaternionNormError);
fprintf(fid2,'\nPUBLIC SYNTHETIC NON-FLIGHT MODEL. NOT CERTIFIED.\n');
end
