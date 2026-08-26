function guidance = vxGuidance(estimator,mission,configuration)
%VXGUIDANCE Convert mission target into bounded translational commands.
positionError=mission.target-estimator.position;
velocityCommand=configuration.controller.positionGain.*positionError;

horizontalLimit=configuration.mission.maxHorizontalSpeed;
verticalLimit=configuration.mission.maxVerticalSpeed;
if mission.mode=="DIVERT" || mission.mode=="DEGRADED_NAV"
    horizontalLimit=configuration.mission.degradedHorizontalSpeed;
    verticalLimit=configuration.mission.degradedVerticalSpeed;
elseif mission.mode=="LANDING" || mission.mode=="CONTROLLED_LANDING"
    horizontalLimit=configuration.mission.landingHorizontalSpeed;
    verticalLimit=configuration.mission.landingVerticalSpeed;
end

horizontalSpeed=norm(velocityCommand(1:2));
if horizontalSpeed>horizontalLimit
    velocityCommand(1:2)=velocityCommand(1:2)*horizontalLimit/horizontalSpeed;
end
velocityCommand(3)=vxClamp(velocityCommand(3),-verticalLimit,verticalLimit);

accelerationCommand=configuration.controller.velocityGain.*(velocityCommand-estimator.velocity);
if mission.mode=="DIVERT" || mission.mode=="DEGRADED_NAV"
    horizontalAccelerationLimit=2.8; verticalAccelerationLimit=2.7;
else
    horizontalAccelerationLimit=4.8; verticalAccelerationLimit=3.4;
end
accelerationCommand(1:2)=vxClamp(accelerationCommand(1:2),...
    -horizontalAccelerationLimit,horizontalAccelerationLimit);
accelerationCommand(3)=vxClamp(accelerationCommand(3),...
    -verticalAccelerationLimit,verticalAccelerationLimit);

horizontalError=mission.target(1:2)-estimator.position(1:2);
if norm(horizontalError)>1
    desiredYaw=atan2(horizontalError(2),horizontalError(1));
else
    euler=vxQuaternionToEuler(estimator.quaternion);
    desiredYaw=euler(3);
end

guidance.positionError=positionError;
guidance.velocityCommand=velocityCommand;
guidance.accelerationCommand=accelerationCommand;
guidance.desiredYaw=desiredYaw;
end
