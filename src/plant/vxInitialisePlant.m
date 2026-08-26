function plant = vxInitialisePlant(configuration)
%VXINITIALISEPLANT Initialise reference plant state.
plant.position = configuration.mission.waypoints(1,:).';
plant.velocity = zeros(3,1);
plant.quaternion = [1;0;0;0];
plant.bodyRate = zeros(3,1);
plant.motorSpeed = zeros(4,1);
plant.motorSpeedCommand = zeros(4,1);
plant.rotorThrust = zeros(4,1);
plant.accelerationWorld = zeros(3,1);
plant.angularAcceleration = zeros(3,1);
plant.time = 0;
end
