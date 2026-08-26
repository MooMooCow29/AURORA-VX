function result = vxSimulateMission(configuration,telemetryCallback,commandProvider)
%VXSIMULATEMISSION Execute the AURORA-VX reference closed-loop mission.
%
% The controller receives only estimator outputs. Plant truth is logged and
% displayed for verification but never enters guidance or control.

if nargin<2, telemetryCallback=[]; end
if nargin<3, commandProvider=[]; end

rng(configuration.runtime.randomSeed,'twister');
plant=vxInitialisePlant(configuration);
sensorState=vxInitialiseSensorState();
estimator=vxInitialiseOperationalEstimator(configuration);
shadowEstimator=vxInitialiseEstimator(configuration);
health=vxInitialiseHealth();
energy=vxInitialiseEnergy(configuration);
mission=vxInitialiseMission(configuration);
allocatorState=vxInitialiseAllocator();
motorSpeedCommand=zeros(4,1);

dt=configuration.runtime.baseSampleTime;
numberOfSteps=floor(configuration.runtime.duration/dt)+1;
log=initialiseLog(numberOfSteps);
events=struct('Time',{},'Severity',{},'Code',{},'Message',{});
stoppedByOperator=false;

events(end+1)=makeEvent(0,"INFO","SYS-CONFIG",...
    configuration.meta.configurationId+" / "+configuration.meta.scenario);
events(end+1)=makeEvent(0,"NOTICE","DATA-SEPARATION",...
    "Truth is simulation-only; control consumes navigation estimates.");

for stepIndex=1:numberOfSteps
    time=(stepIndex-1)*dt;
    command=vxInitialiseCommand();

    if ~isempty(commandProvider)
        command=commandProvider();
        while command.pause && ~command.stop
            drawnow; pause(0.04); command=commandProvider();
        end
        if command.stop
            stoppedByOperator=true;
            break;
        end
        if command.injectGNSS
            configuration.faults.gnss.enabled=true;
            configuration.faults.gnss.startTime=time;
            configuration.faults.gnss.duration=12;
            events(end+1)=makeEvent(time,"CAUTION","OP-GNSS-INJECT",...
                "Operator injected a 12-second GNSS interruption."); %#ok<AGROW>
        end
        if command.injectRotor
            configuration.faults.rotor.enabled=true;
            configuration.faults.rotor.startTime=time;
            configuration.faults.rotor.index=3;
            configuration.faults.rotor.effectiveness=0.78;
            events(end+1)=makeEvent(time,"CAUTION","OP-ROTOR-INJECT",...
                "Operator injected Rotor 3 effectiveness degradation."); %#ok<AGROW>
        end
    end

    eventStartIndex=numel(events)+1;

    [sensors,sensorState]=vxSensorModel(plant,sensorState,configuration,time);
    [estimator,estimatorDiagnostic]=vxOperationalEstimatorStep( ...
        estimator,sensors,configuration,time);
    [shadowEstimator,shadowDiagnostic]=vxEstimatorStep( ...
        shadowEstimator,sensors,configuration,time);
    [health,healthEvents]=vxHealthMonitor(health,sensors,motorSpeedCommand,...
        estimator,energy,configuration,time);
    events=appendEvents(events,healthEvents);

    [mission,missionEvents]=vxMissionManager(mission,estimator,health,...
        energy,configuration,command,time);
    events=appendEvents(events,missionEvents);

    guidance=vxGuidance(estimator,mission,configuration);
    if mission.mode=="PRE_FLIGHT"
        control.requestedWrench=zeros(4,1);
        [allocation,allocatorState]=vxControlAllocator(control.requestedWrench,...
            health,allocatorState,configuration);
        motorSpeedCommand=zeros(4,1);
        allocation.motorSpeedCommand=motorSpeedCommand;
        allocation.thrustCommand=zeros(4,1);
        allocation.achievedWrench=zeros(4,1);
        allocation.wrenchResidual=zeros(4,1);
        allocation.saturated=false(4,1);
        allocation.saturationFraction=0;
    else
        control=vxFlightController(estimator,guidance,configuration);
        [allocation,allocatorState]=vxControlAllocator(control.requestedWrench,...
            health,allocatorState,configuration);
        motorSpeedCommand=allocation.motorSpeedCommand;
    end

    [plant,plantDiagnostic]=vxPropagatePlant(plant,motorSpeedCommand,configuration,time);
    energy=vxEnergyStep(energy,plant.motorSpeed,configuration,time);

    log=writeLog(log,stepIndex,time,plant,estimator,shadowEstimator, ...
        health,energy,mission,guidance,allocation,sensors,plantDiagnostic, ...
        estimatorDiagnostic,shadowDiagnostic);

    if ~isempty(telemetryCallback) && ...
            (mod(stepIndex-1,configuration.runtime.renderEvery)==0 || mission.complete)
        newEvents=events(eventStartIndex:end);
        telemetry=makeTelemetry(time,plant,estimator,health,energy,mission,...
            guidance,allocation,sensors,plantDiagnostic,newEvents,configuration);
        telemetryCallback(telemetry);
    end

    if mission.complete
        events(end+1)=makeEvent(time,"INFO","MIS-COMPLETE",...
            "Vehicle reached the commanded landing zone and entered safe state."); %#ok<AGROW>
        break;
    end

    if ~isempty(telemetryCallback) && configuration.runtime.realTimeFactor>0
        pause(max(0,dt/configuration.runtime.realTimeFactor));
    end
end

lastIndex=max(1,stepIndex);
log=trimLog(log,lastIndex);

result.Configuration=configuration;
result.Log=log;
result.Events=events;
result.FinalPlant=plant;
result.FinalEstimator=estimator;
result.FinalShadowEstimator=shadowEstimator;
result.FinalHealth=health;
result.FinalEnergy=energy;
result.FinalMission=mission;
result.MissionComplete=mission.complete;
result.StoppedByOperator=stoppedByOperator;
result.GeneratedAt=datetime('now');
result.Verification=vxVerifyMission(result);
end

function log=initialiseLog(n)
log.time=zeros(n,1);
log.truePosition=zeros(n,3);
log.estimatedPosition=zeros(n,3);
log.trueVelocity=zeros(n,3);
log.estimatedVelocity=zeros(n,3);
log.trueQuaternion=zeros(n,4);
log.estimatedQuaternion=zeros(n,4);
log.shadowEstimatedPosition=zeros(n,3);
log.shadowEstimatedQuaternion=zeros(n,4);
log.euler=zeros(n,3);
log.soc=zeros(n,1);
log.voltage=zeros(n,1);
log.current=zeros(n,1);
log.temperature=zeros(n,1);
log.uncertainty=zeros(n,1);
log.gnssValid=false(n,1);
log.rotorEffectivenessEstimate=zeros(n,4);
log.rotorEffectivenessTruth=zeros(n,4);
log.motorSpeedCommand=zeros(n,4);
log.motorSpeedActual=zeros(n,4);
log.target=zeros(n,3);
log.positionError=zeros(n,3);
log.wrenchResidual=zeros(n,4);
log.saturationFraction=zeros(n,1);
log.quaternionNorm=zeros(n,1);
log.covarianceTrace=zeros(n,1);
log.shadowUncertainty=zeros(n,1);
log.mode=strings(n,1);
log.navigationMode=strings(n,1);
end

function log=writeLog(log,index,time,plant,estimator,shadowEstimator, ...
        health,energy,mission,guidance,allocation,sensors,plantDiagnostic, ...
        estimatorDiagnostic,shadowDiagnostic)
log.time(index)=time;
log.truePosition(index,:)=plant.position.';
log.estimatedPosition(index,:)=estimator.position.';
log.trueVelocity(index,:)=plant.velocity.';
log.estimatedVelocity(index,:)=estimator.velocity.';
log.trueQuaternion(index,:)=plant.quaternion.';
log.estimatedQuaternion(index,:)=estimator.quaternion.';
log.shadowEstimatedPosition(index,:)=shadowEstimator.position.';
log.shadowEstimatedQuaternion(index,:)=shadowEstimator.quaternion.';
log.euler(index,:)=vxQuaternionToEuler(plant.quaternion).';
log.soc(index)=energy.soc;
log.voltage(index)=energy.terminalVoltage;
log.current(index)=energy.current;
log.temperature(index)=energy.temperature;
log.uncertainty(index)=estimator.positionUncertainty;
log.gnssValid(index)=sensors.GNSS.Valid;
log.rotorEffectivenessEstimate(index,:)=health.rotorEffectivenessEstimate.';
log.rotorEffectivenessTruth(index,:)=plantDiagnostic.effectivenessTruth.';
log.motorSpeedCommand(index,:)=allocation.motorSpeedCommand.';
log.motorSpeedActual(index,:)=plant.motorSpeed.';
log.target(index,:)=mission.target.';
log.positionError(index,:)=guidance.positionError.';
log.wrenchResidual(index,:)=allocation.wrenchResidual.';
log.saturationFraction(index)=allocation.saturationFraction;
log.quaternionNorm(index)=plantDiagnostic.quaternionNorm;
log.covarianceTrace(index)=shadowDiagnostic.CovarianceTrace;
log.shadowUncertainty(index)=shadowEstimator.positionUncertainty;
log.mode(index)=mission.mode;
log.navigationMode(index)=estimator.navigationMode;
end

function log=trimLog(log,lastIndex)
names=fieldnames(log);
for index=1:numel(names)
    value=log.(names{index});
    log.(names{index})=value(1:lastIndex,:);
end
end

function telemetry=makeTelemetry(time,plant,estimator,health,energy,mission,...
        guidance,allocation,sensors,plantDiagnostic,newEvents,configuration)
telemetry.Time=time;
telemetry.TruePosition=plant.position;
telemetry.EstimatedPosition=estimator.position;
telemetry.TrueQuaternion=plant.quaternion;
telemetry.EstimatedQuaternion=estimator.quaternion;
telemetry.Euler=vxQuaternionToEuler(plant.quaternion);
telemetry.Velocity=plant.velocity;
telemetry.Mode=mission.mode;
telemetry.NavigationMode=estimator.navigationMode;
telemetry.Target=mission.target;
telemetry.Route=mission.route;
telemetry.WaypointIndex=mission.waypointIndex;
telemetry.SOC=energy.soc;
telemetry.Voltage=energy.terminalVoltage;
telemetry.Current=energy.current;
telemetry.Temperature=energy.temperature;
telemetry.Uncertainty=estimator.positionUncertainty;
telemetry.GNSSValid=sensors.GNSS.Valid;
telemetry.GNSSAge=sensors.GNSS.Age;
telemetry.RotorConfirmed=health.rotorConfirmed;
telemetry.RotorIndex=health.rotorIndex;
telemetry.RotorEffectivenessEstimate=health.rotorEffectivenessEstimate;
telemetry.RotorEffectivenessTruth=plantDiagnostic.effectivenessTruth;
telemetry.MotorSpeedCommand=allocation.motorSpeedCommand;
telemetry.MotorSpeedActual=plant.motorSpeed;
telemetry.WrenchResidual=allocation.wrenchResidual;
telemetry.SaturationFraction=allocation.saturationFraction;
telemetry.PositionError=guidance.positionError;
telemetry.QuaternionNorm=plantDiagnostic.quaternionNorm;
telemetry.NewEvents=newEvents;
telemetry.ConfigurationId=configuration.meta.configurationId;
telemetry.MissionId=configuration.meta.missionId;
end

function events=appendEvents(events,newEvents)
if ~isempty(newEvents), events=[events,newEvents]; end %#ok<AGROW>
end

function output=makeEvent(time,severity,code,message)
output=struct('Time',time,'Severity',string(severity),'Code',string(code),'Message',string(message));
end
