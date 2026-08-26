function [plant,diagnostic] = vxPropagatePlant(plant,motorSpeedCommand,configuration,time)
%VXPROPAGATEPLANT Quaternion rigid-body, motor and aerodynamic plant.

dt = configuration.runtime.baseSampleTime;
vehicle = configuration.vehicle;

commandDelta = motorSpeedCommand(:)-plant.motorSpeedCommand;
maximumCommandDelta = vehicle.motorSlewRate*dt;
plant.motorSpeedCommand = plant.motorSpeedCommand + ...
    vxClamp(commandDelta,-maximumCommandDelta,maximumCommandDelta);
plant.motorSpeedCommand = vxClamp(plant.motorSpeedCommand,0,vehicle.maximumRotorSpeed);

motorAcceleration = (plant.motorSpeedCommand-plant.motorSpeed)/vehicle.motorTimeConstant;
plant.motorSpeed = vxClamp(plant.motorSpeed+motorAcceleration*dt,0,vehicle.maximumRotorSpeed);

effectiveness = ones(4,1);
if configuration.faults.rotor.enabled && time>=configuration.faults.rotor.startTime
    effectiveness(configuration.faults.rotor.index)=configuration.faults.rotor.effectiveness;
end

plant.rotorThrust = vehicle.thrustCoefficient*plant.motorSpeed.^2.*effectiveness;

arm = vehicle.armLength/sqrt(2);
yawCoefficient = vehicle.yawMomentPerThrust;
allocationMatrix = [
    1,1,1,1;
    arm,arm,-arm,-arm;
    -arm,arm,arm,-arm;
    yawCoefficient,-yawCoefficient,yawCoefficient,-yawCoefficient
];
wrench = allocationMatrix*plant.rotorThrust;

rotationBodyToWorld = vxQuaternionToDCM(plant.quaternion);
wind = vxWindField(configuration,time);
relativeAirVelocity = plant.velocity-wind;
dragForce = -vehicle.linearDrag.*relativeAirVelocity;
gravityVector = [0;0;-configuration.environment.gravity];
thrustWorld = rotationBodyToWorld*[0;0;wrench(1)];

plant.accelerationWorld = (thrustWorld+dragForce)/vehicle.mass+gravityVector;

inertia = vehicle.inertia;
plant.angularAcceleration = inertia\( ...
    wrench(2:4)-cross(plant.bodyRate,inertia*plant.bodyRate)- ...
    vehicle.rotationalDamping.*plant.bodyRate);

plant.velocity = plant.velocity+plant.accelerationWorld*dt;
plant.position = plant.position+plant.velocity*dt;
plant.bodyRate = plant.bodyRate+plant.angularAcceleration*dt;
plant.bodyRate = vxClamp(plant.bodyRate,-vehicle.maximumBodyRate,vehicle.maximumBodyRate);
plant.quaternion = vxQuaternionIntegrate(plant.quaternion,plant.bodyRate,dt);

if plant.position(3)<0
    plant.position(3)=0;
    plant.velocity(3)=max(0,plant.velocity(3));
    plant.bodyRate=0.78*plant.bodyRate;
end

plant.time=time;
diagnostic.wind=wind;
diagnostic.effectivenessTruth=effectiveness;
diagnostic.wrench=wrench;
diagnostic.quaternionNorm=norm(plant.quaternion);
diagnostic.motorAcceleration=motorAcceleration;
end
