function [allocation,allocatorState] = vxControlAllocator(requestedWrench,health,allocatorState,configuration)
%VXCONTROLALLOCATOR Regularised fault-aware allocation without optimisation toolbox.

v=configuration.vehicle;
arm=v.armLength/sqrt(2);
c=v.yawMomentPerThrust;
B=[1,1,1,1;arm,arm,-arm,-arm;-arm,arm,arm,-arm;c,-c,c,-c];

effectiveness=max(0.55,health.rotorEffectivenessEstimate);
A=B*diag(effectiveness);
W=configuration.controller.wrenchWeight;
lambda=configuration.controller.allocatorRegularisation;

lhs=A.'*W*A+lambda*eye(4);
rhs=A.'*W*requestedWrench+lambda*allocatorState.previousThrustCommand;
rawThrustCommand=lhs\rhs;

maximumThrust=v.thrustCoefficient*v.maximumRotorSpeed^2;
thrustCommand=vxClamp(rawThrustCommand,0,maximumThrust);
motorSpeedCommand=sqrt(max(thrustCommand,0)/v.thrustCoefficient);
allocatorState.previousThrustCommand=thrustCommand;

achievedWrench=A*thrustCommand;
allocation.motorSpeedCommand=motorSpeedCommand;
allocation.thrustCommand=thrustCommand;
allocation.rawThrustCommand=rawThrustCommand;
allocation.achievedWrench=achievedWrench;
allocation.wrenchResidual=requestedWrench-achievedWrench;
allocation.effectivenessUsed=effectiveness;
allocation.saturated=abs(thrustCommand-rawThrustCommand)>1e-8;
allocation.saturationFraction=mean(allocation.saturated);
end
