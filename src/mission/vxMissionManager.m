function [mission,newEvents] = vxMissionManager(mission,estimator,health,energy,configuration,command,time)
%VXMISSIONMANAGER Supervisory mission and contingency logic.

newEvents=struct('Time',{},'Severity',{},'Code',{},'Message',{});
previousMode=mission.mode;
previousWaypoint=mission.waypointIndex;

if command.safeLand && ~mission.commandedLanding
    mission.route=[estimator.position.';estimator.position(1),estimator.position(2),0];
    mission.waypointIndex=2;
    mission.target=mission.route(2,:).';
    mission.commandedLanding=true;
    mission.diverted=true;
    mission.mode="CONTROLLED_LANDING";
    newEvents(end+1)=makeEvent(time,"CAUTION","MIS-SAFE-LAND",...
        "Operator requested controlled landing at current horizontal position."); %#ok<AGROW>
end

energyMarginLow=energy.soc<=configuration.battery.reserveSOC+0.075;
if (health.rotorConfirmed || energyMarginLow) && ~mission.diverted && ~mission.commandedLanding
    alternate=configuration.mission.alternateLanding;
    transitAltitude=max(30,estimator.position(3));
    mission.route=[estimator.position.';alternate(1),alternate(2),transitAltitude;alternate];
    mission.waypointIndex=2;
    mission.target=mission.route(2,:).';
    mission.diverted=true;
    mission.mode="DIVERT";
    newEvents(end+1)=makeEvent(time,"CAUTION","MIS-DIVERT",...
        "Contingency manager selected the predeclared alternate landing site."); %#ok<AGROW>
end

if time<configuration.mission.preflightDuration
    mission.mode="PRE_FLIGHT";
    mission.target=mission.route(mission.waypointIndex,:).';
else
    mission.target=mission.route(mission.waypointIndex,:).';
    distanceToTarget=norm(mission.target-estimator.position);
    if distanceToTarget<=configuration.mission.acceptanceRadius
        if mission.waypointIndex<size(mission.route,1)
            mission.waypointIndex=mission.waypointIndex+1;
            mission.target=mission.route(mission.waypointIndex,:).';
        elseif estimator.position(3)<1.3 && norm(estimator.velocity)<2.8
            mission.complete=true;
            mission.mode="COMPLETE";
        end
    end

    if ~mission.complete
        if mission.waypointIndex==size(mission.route,1)
            if mission.commandedLanding, mission.mode="CONTROLLED_LANDING"; else, mission.mode="LANDING"; end
        elseif mission.diverted
            mission.mode="DIVERT";
        elseif estimator.navigationMode=="GNSS_DENIED"
            mission.mode="DEGRADED_NAV";
        elseif mission.waypointIndex==2 && estimator.position(3)<mission.target(3)-4
            mission.mode="TAKEOFF";
        else
            mission.mode="MISSION";
        end
    end
end

if mission.waypointIndex~=previousWaypoint
    newEvents(end+1)=makeEvent(time,"INFO","NAV-WP-ACCEPT",...
        sprintf('Waypoint %d accepted; tracking waypoint %d.',previousWaypoint,mission.waypointIndex)); %#ok<AGROW>
end
if mission.mode~=previousMode
    newEvents(end+1)=makeEvent(time,"INFO","MIS-STATE",...
        sprintf('Mission state transition: %s -> %s.',previousMode,mission.mode)); %#ok<AGROW>
end
end

function output=makeEvent(time,severity,code,message)
output=struct('Time',time,'Severity',string(severity),'Code',string(code),'Message',string(message));
end
