function output = vxMilCoreVector(input)
%VXMILCOREVECTOR Deterministic vector interface for Simulink MIL execution.
%
% Input layout:
%  1:3 position, 4:6 velocity, 7:10 quaternion, 11:13 body rate,
%  14:16 target, 17 mode code, 18:21 rotor effectiveness,
%  22:25 previous rotor thrust command.
%
% Output layout:
%  1:3 velocity command, 4:6 acceleration command,
%  7:10 requested wrench, 11:14 motor-speed command,
%  15:18 achieved-wrench residual.

input=input(:);
configuration=vxDefaultConfiguration("nominal");
estimator.position=input(1:3);
estimator.velocity=input(4:6);
estimator.quaternion=vxQuaternionNormalise(input(7:10));
estimator.bodyRate=input(11:13);
mission.target=input(14:16);
mission.mode=decodeMode(round(input(17)));
health.rotorEffectivenessEstimate=vxClamp(input(18:21),0.55,1.15);
allocatorState.previousThrustCommand=max(0,input(22:25));

guidance=vxGuidance(estimator,mission,configuration);
control=vxFlightController(estimator,guidance,configuration);
[allocation,~]=vxControlAllocator(control.requestedWrench,health, ...
    allocatorState,configuration);

output=[guidance.velocityCommand;guidance.accelerationCommand; ...
    control.requestedWrench;allocation.motorSpeedCommand; ...
    allocation.wrenchResidual];
end

function mode=decodeMode(code)
switch code
    case 1, mode="TAKEOFF";
    case 2, mode="MISSION";
    case 3, mode="DEGRADED_NAV";
    case 4, mode="DIVERT";
    case 5, mode="LANDING";
    case 6, mode="CONTROLLED_LANDING";
    otherwise, mode="MISSION";
end
end
