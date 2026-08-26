function tests=test_vxAllocator
tests=functiontests(localfunctions);
end
function degradedRotorChangesCommand(testCase)
configuration=vxDefaultConfiguration("rotor");
state=vxInitialiseAllocator();
health=vxInitialiseHealth();
requested=[configuration.vehicle.mass*configuration.environment.gravity;0;0;0];
[nominal,state]=vxControlAllocator(requested,health,state,configuration);
health.rotorEffectivenessEstimate(3)=0.75;
health.rotorConfirmed=true;
[degraded,~]=vxControlAllocator(requested,health,state,configuration);
verifyGreaterThan(testCase,degraded.motorSpeedCommand(3),nominal.motorSpeedCommand(3));
verifyLessThan(testCase,norm(degraded.wrenchResidual),20);
end
