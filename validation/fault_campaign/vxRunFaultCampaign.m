function report = vxRunFaultCampaign(numberOfRuns)
%VXRUNFAULTCAMPAIGN Execute a reproducible randomized assurance campaign.

if nargin<1, numberOfRuns=40; end
projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','fault_campaign');
if ~isfolder(outputFolder), mkdir(outputFolder); end

runNumber=(1:numberOfRuns)';
seed=zeros(numberOfRuns,1);
massKg=zeros(numberOfRuns,1);
windMagnitude=zeros(numberOfRuns,1);
gnssStart=zeros(numberOfRuns,1);
gnssDuration=zeros(numberOfRuns,1);
rotorStart=zeros(numberOfRuns,1);
rotorIndex=zeros(numberOfRuns,1);
rotorEffectiveness=zeros(numberOfRuns,1);
missionComplete=false(numberOfRuns,1);
diverted=false(numberOfRuns,1);
maxDeniedError=zeros(numberOfRuns,1);
detectionLatency=zeros(numberOfRuns,1);
finalSOC=zeros(numberOfRuns,1);

for runIndex=1:numberOfRuns
    rng(77000+runIndex,'twister');
    configuration=vxDefaultConfiguration("combined");
    configuration.runtime.randomSeed=77000+runIndex;
    configuration.runtime.realTimeFactor=0;
    configuration.runtime.baseSampleTime=0.01;
    configuration.runtime.duration=150;
    configuration.vehicle.mass=configuration.vehicle.mass*(0.90+0.20*rand);
    configuration.environment.baseWind=configuration.environment.baseWind.*(0.6+1.2*rand(3,1));
    configuration.environment.gustAmplitude=configuration.environment.gustAmplitude.*(0.7+1.0*rand(3,1));
    configuration.faults.gnss.startTime=18+16*rand;
    configuration.faults.gnss.duration=8+10*rand;
    configuration.faults.rotor.startTime=35+20*rand;
    configuration.faults.rotor.index=randi(4);
    configuration.faults.rotor.effectiveness=0.70+0.15*rand;

    result=vxSimulateMission(configuration);
    seed(runIndex)=configuration.runtime.randomSeed;
    massKg(runIndex)=configuration.vehicle.mass;
    windMagnitude(runIndex)=norm(configuration.environment.baseWind);
    gnssStart(runIndex)=configuration.faults.gnss.startTime;
    gnssDuration(runIndex)=configuration.faults.gnss.duration;
    rotorStart(runIndex)=configuration.faults.rotor.startTime;
    rotorIndex(runIndex)=configuration.faults.rotor.index;
    rotorEffectiveness(runIndex)=configuration.faults.rotor.effectiveness;
    missionComplete(runIndex)=result.MissionComplete;
    diverted(runIndex)=result.FinalMission.diverted;
    maxDeniedError(runIndex)=result.Verification.MaximumDeniedError;
    detectionLatency(runIndex)=result.Verification.RotorDetectionLatency;
    finalSOC(runIndex)=result.Verification.FinalSOC;
end

T=table(runNumber,seed,massKg,windMagnitude,gnssStart,gnssDuration, ...
    rotorStart,rotorIndex,rotorEffectiveness,missionComplete,diverted, ...
    maxDeniedError,detectionLatency,finalSOC, ...
    'VariableNames',{'Run','Seed','Mass_kg','WindMagnitude_mps', ...
    'GNSSStart_s','GNSSDuration_s','RotorStart_s','RotorIndex', ...
    'RotorEffectiveness','MissionComplete','Diverted','MaxDeniedError_m', ...
    'DetectionLatency_s','FinalSOC'});
writetable(T,fullfile(outputFolder,'fault_campaign.csv'));

baselineConfiguration=vxDefaultConfiguration("combined");
report=struct;
report.Runs=numberOfRuns;
report.MissionSuccessRate=mean(T.MissionComplete);
report.DiversionRate=mean(T.Diverted);
report.DeniedErrorP95=vxPercentile(T.MaxDeniedError_m,95);
if any(~isfinite(T.DetectionLatency_s))
    report.DetectionLatencyP95=inf;
else
    report.DetectionLatencyP95=vxPercentile(T.DetectionLatency_s,95);
end
report.FinalSOCP05=vxPercentile(T.FinalSOC,5);
report.Passed=report.MissionSuccessRate>=0.95 && ...
    report.DeniedErrorP95<18 && report.DetectionLatencyP95<2.5 && ...
    report.FinalSOCP05>baselineConfiguration.battery.reserveSOC;
report.GeneratedAt=datetime('now');
[~,worstIndex]=max(T.MaxDeniedError_m+5*T.DetectionLatency_s);
report.WorstCase=T(worstIndex,:);
save(fullfile(outputFolder,'fault_campaign.mat'),'report','T');
if ~report.Passed
    error('AURORA:FaultCampaignFailed','Randomized fault-campaign gate failed.');
end
end
