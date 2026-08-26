function report = vxRunESKFMonteCarlo(numberOfTrials)
%VXRUNESKFMONTECARLO Statistical qualification of the 15-state ESKF.
%
% The campaign varies initial state, gyro/accelerometer bias, measurement
% noise and GNSS outage timing. It does not use the flight-controller plant,
% so estimator evidence is not obscured by controller behaviour.

if nargin<1, numberOfTrials=100; end
projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','eskf');
if ~isfolder(outputFolder), mkdir(outputFolder); end

if numberOfTrials<1
    error('AURORA:InvalidTrialCount','numberOfTrials must be at least one.');
end
prototype=vxESKFQualificationTrial(1001);
results=repmat(prototype,numberOfTrials,1);
results(1)=prototype;
for index=2:numberOfTrials
    results(index)=vxESKFQualificationTrial(1000+index);
end

T=struct2table(results);
writetable(T,fullfile(outputFolder,'eskf_trials.csv'));

report=struct;
report.Trials=numberOfTrials;
report.Divergences=sum(T.Diverged);
report.DivergenceRate=mean(T.Diverged);
valid=T(~T.Diverged,:);
metrics=["PositionRMSE_m" "AttitudeRMSE_deg" "MaxOutageError_m" ...
    "FinalPositionError_m" "RecoveryTime_s" "PositionNEESMean" ...
    "NIS3Mean" "NIS1Mean" "GyroBiasError_deg_s" "AccelBiasError_mps2"];
for metric=metrics
    report.(metric)=metricStatistics(valid.(metric));
end
report.RecoveryFailureRate=mean(isinf(valid.RecoveryTime_s));
report.OutlierMeasurements=sum(valid.OutlierAttempts);
report.OutlierRejectionRate=sum(valid.OutlierRejected)/max(1,report.OutlierMeasurements);
report.NominalGNSSMeasurements=sum(valid.NominalGNSSAttempts);
report.NominalGNSSAcceptanceRate=sum(valid.NominalGNSSAccepted)/ ...
    max(1,report.NominalGNSSMeasurements);

report.PassCriteria=struct( ...
    'DivergenceRate',report.DivergenceRate<=0.01, ...
    'PositionRMSE',report.PositionRMSE_m.P95<2.0, ...
    'OutageError',report.MaxOutageError_m.P95<15.0, ...
    'AttitudeRMSE',report.AttitudeRMSE_deg.P95<3.0, ...
    'RecoveryTime',report.RecoveryTime_s.P95<8.0, ...
    'RecoveryFailureRate',report.RecoveryFailureRate<=0.01, ...
    'OutlierRejection',report.OutlierRejectionRate>0.90, ...
    'NominalGNSSAcceptance',report.NominalGNSSAcceptanceRate>0.95);
report.Passed=report.PassCriteria.DivergenceRate && ...
    report.PassCriteria.PositionRMSE && report.PassCriteria.OutageError && ...
    report.PassCriteria.AttitudeRMSE && report.PassCriteria.RecoveryTime && ...
    report.PassCriteria.RecoveryFailureRate && report.PassCriteria.OutlierRejection && ...
    report.PassCriteria.NominalGNSSAcceptance;
report.GeneratedAt=datetime('now');

save(fullfile(outputFolder,'eskf_qualification.mat'),'report','results','T');
fid=fopen(fullfile(outputFolder,'eskf_summary.json'),'w');
cleanup=onCleanup(@()fclose(fid));
fprintf(fid,'%s',jsonencode(report,'PrettyPrint',true));

figureHandle=figure('Visible','off','Name','AURORA-VX ESKF Qualification');
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
nexttile; histogram(valid.PositionRMSE_m); xlabel('Position RMSE [m]'); ylabel('Trials'); grid on;
nexttile; histogram(valid.MaxOutageError_m); xlabel('Maximum outage error [m]'); ylabel('Trials'); grid on;
nexttile; histogram(valid.AttitudeRMSE_deg); xlabel('Attitude RMSE [deg]'); ylabel('Trials'); grid on;
nexttile; histogram(valid.PositionNEESMean); xlabel('Mean position NEES'); ylabel('Trials'); grid on;
exportgraphics(figureHandle,fullfile(outputFolder,'eskf_distributions.png'),'Resolution',180);
close(figureHandle);

if ~report.Passed
    error('AURORA:ESKFQualificationFailed', ...
        'The ESKF statistical qualification criteria were not all met.');
end
end

function statistics=metricStatistics(values)
finiteValues=values(isfinite(values));
if isempty(finiteValues)
    statistics=struct('Mean',inf,'P50',inf,'P95',inf,'Maximum',inf);
else
    statistics=struct('Mean',mean(finiteValues), ...
        'P50',vxPercentile(finiteValues,50), ...
        'P95',vxPercentile(finiteValues,95), ...
        'Maximum',max(finiteValues));
end
end
