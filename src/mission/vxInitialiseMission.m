function mission = vxInitialiseMission(configuration)
%VXINITIALISEMISSION Initialise supervisory mission state.
mission.route=configuration.mission.waypoints;
mission.waypointIndex=2;
mission.target=mission.route(2,:).';
mission.mode="PRE_FLIGHT";
mission.previousMode="";
mission.diverted=false;
mission.complete=false;
mission.commandedLanding=false;
end
