function result = vxRunClosedLoopHardwareHIL(portName,scenarioName)
%VXRUNCLOSEDLOOPHARDWAREHIL Execute plant/sensors on host and avionics on target.
%
% This is the physical HIL boundary for v2.2. The MATLAB host owns plant,
% environment, sensors, navigation, health, energy and mission management.
% Guidance, flight control and allocation execute on the serial target.
if nargin<2, scenarioName="combined"; end
projectRoot=AURORA_VX_startup();
configuration=vxDefaultConfiguration(scenarioName);
configuration.runtime.realTimeFactor=0;
link=AuroraHilLink(portName,921600);
cleanup=onCleanup(@()delete(link));

rng(configuration.runtime.randomSeed,'twister');
plant=vxInitialisePlant(configuration);
sensorState=vxInitialiseSensorState();
estimator=vxInitialiseOperationalEstimator(configuration);
shadowEstimator=vxInitialiseEstimator(configuration);
health=vxInitialiseHealth();
energy=vxInitialiseEnergy(configuration);
mission=vxInitialiseMission(configuration);
previousThrust=zeros(4,1);
numberOfSteps=floor(configuration.runtime.duration/configuration.runtime.baseSampleTime)+1;
log.time=zeros(numberOfSteps,1); log.position=zeros(numberOfSteps,3);
log.motorSpeed=zeros(numberOfSteps,4); log.execution_ns=zeros(numberOfSteps,1);
log.status=zeros(numberOfSteps,1,'uint32'); log.mode=strings(numberOfSteps,1);

for stepIndex=1:numberOfSteps
    time=(stepIndex-1)*configuration.runtime.baseSampleTime;
    [sensors,sensorState]=vxSensorModel(plant,sensorState,configuration,time);
    [estimator,~]=vxOperationalEstimatorStep(estimator,sensors,configuration,time);
    [shadowEstimator,~]=vxEstimatorStep(shadowEstimator,sensors,configuration,time); %#ok<NASGU>
    [health,~]=vxHealthMonitor(health,sensors,plant.motorSpeedCommand,estimator,energy,configuration,time);
    [mission,~]=vxMissionManager(mission,estimator,health,energy,configuration,vxInitialiseCommand(),time);
    embeddedInput=[estimator.position;estimator.velocity;estimator.quaternion; ...
        estimator.bodyRate;mission.target;vxMissionModeCode(mission.mode); ...
        health.rotorEffectivenessEstimate;previousThrust];
    response=link.step(embeddedInput,stepIndex);
    motorSpeed=response.Output(11:14);
    previousThrust=configuration.vehicle.thrustCoefficient*motorSpeed.^2;
    [plant,~]=vxPropagatePlant(plant,motorSpeed,configuration,time);
    energy=vxEnergyStep(energy,plant.motorSpeed,configuration,time);
    log.time(stepIndex)=time; log.position(stepIndex,:)=plant.position.';
    log.motorSpeed(stepIndex,:)=motorSpeed.'; log.execution_ns(stepIndex)=double(response.Execution_ns);
    log.status(stepIndex)=response.Status; log.mode(stepIndex)=mission.mode;
    if mission.complete, break; end
end
fields=fieldnames(log); for index=1:numel(fields), log.(fields{index})=log.(fields{index})(1:stepIndex,:); end
result=struct('Configuration',configuration,'Log',log,'FinalPlant',plant, ...
    'FinalMission',mission,'FinalEnergy',energy,'LinkStatistics',link.Statistics, ...
    'MissionComplete',mission.complete,'GeneratedAt',datetime('now'));
outputFolder=fullfile(projectRoot,'results','hardware_hil');
if ~isfolder(outputFolder), mkdir(outputFolder); end
save(fullfile(outputFolder,'closed_loop_hil.mat'),'result','-v7.3');
end
