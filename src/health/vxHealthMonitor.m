function [health,newEvents] = vxHealthMonitor(health,sensors,motorSpeedCommand,estimator,energy,configuration,time)
%VXHEALTHMONITOR Deterministic GNSS, rotor and energy monitoring.

dt=configuration.runtime.baseSampleTime;
settings=configuration.health;
newEvents=struct('Time',{},'Severity',{},'Code',{},'Message',{});

previousGnss=health.gnssAvailable;
health.gnssAvailable=sensors.GNSS.Valid;
if previousGnss && ~health.gnssAvailable
    newEvents(end+1)=makeEvent(time,"CAUTION","NAV-GNSS-LOSS",...
        "GNSS unavailable; estimator operating in propagation mode."); %#ok<AGROW>
elseif ~previousGnss && health.gnssAvailable
    newEvents(end+1)=makeEvent(time,"INFO","NAV-GNSS-RECOVER",...
        "GNSS restored and eligible for innovation gating."); %#ok<AGROW>
end

commandRate=abs(motorSpeedCommand-health.previousMotorCommand)/dt;
health.previousMotorCommand=motorSpeedCommand;

if sensors.Propulsion.NewSample && sensors.Propulsion.Valid
    sampleDt=1/configuration.sensors.rpmRate;
    for rotorIndex=1:4
        command=motorSpeedCommand(rotorIndex);
        if command>=settings.rotorMinimumCommandSpeed && commandRate(rotorIndex)<=settings.commandSettledRate
            instantaneous=vxClamp((sensors.Propulsion.RotorSpeed(rotorIndex)/command)^2,0,1.25);
            alpha=settings.rotorLowPassAlpha;
            health.rotorEffectivenessEstimate(rotorIndex)=...
                alpha*health.rotorEffectivenessEstimate(rotorIndex)+(1-alpha)*instantaneous;
        end
        if health.rotorEffectivenessEstimate(rotorIndex)<settings.rotorDetectionThreshold
            health.rotorPersistence(rotorIndex)=health.rotorPersistence(rotorIndex)+sampleDt;
        elseif health.rotorEffectivenessEstimate(rotorIndex)>settings.rotorRecoveryThreshold
            health.rotorPersistence(rotorIndex)=max(0,health.rotorPersistence(rotorIndex)-2*sampleDt);
        end
    end
end

[maximumPersistence,suspectRotor]=max(health.rotorPersistence);
if ~health.rotorConfirmed && maximumPersistence>=settings.rotorConfirmationTime
    health.rotorConfirmed=true;
    health.rotorIndex=suspectRotor;
    health.rotorDetectionTime=time;
    message=sprintf(['Rotor %d effectiveness confirmed below threshold; '...
        'reconfigurable allocation and reduced envelope requested.'],suspectRotor);
    newEvents(end+1)=makeEvent(time,"FAULT","PROP-ROTOR-DEG",message); %#ok<AGROW>
end

health.navigationStatus=estimator.navigationMode;
previousEnergyStatus=health.energyStatus;
if energy.soc<=configuration.battery.reserveSOC
    health.energyStatus="CRITICAL";
elseif energy.soc<=configuration.battery.reserveSOC+0.075
    health.energyStatus="RESERVE";
else
    health.energyStatus="NOMINAL";
end
if previousEnergyStatus~=health.energyStatus
    message=sprintf('Energy state transition: %s -> %s.',previousEnergyStatus,health.energyStatus);
    newEvents(end+1)=makeEvent(time,"CAUTION","ENG-STATE",message); %#ok<AGROW>
end

faultList=strings(0,1);
if ~health.gnssAvailable, faultList(end+1)="GNSS_UNAVAILABLE"; end %#ok<AGROW>
if health.rotorConfirmed, faultList(end+1)="ROTOR_"+string(health.rotorIndex)+"_DEGRADED"; end %#ok<AGROW>
if health.energyStatus~="NOMINAL", faultList(end+1)="ENERGY_"+health.energyStatus; end %#ok<AGROW>
health.activeFaults=faultList;
end

function output=makeEvent(time,severity,code,message)
output=struct('Time',time,'Severity',string(severity),'Code',string(code),'Message',string(message));
end
