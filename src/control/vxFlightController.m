function control = vxFlightController(estimator,guidance,configuration)
%VXFLIGHTCONTROLLER Cascaded translational and quaternion attitude controller.

g=configuration.environment.gravity;
maximumTilt=configuration.vehicle.maximumTilt;
desiredRoll=vxClamp(-guidance.accelerationCommand(2)/g,-maximumTilt,maximumTilt);
desiredPitch=vxClamp(guidance.accelerationCommand(1)/g,-maximumTilt,maximumTilt);
desiredEuler=[desiredRoll;desiredPitch;guidance.desiredYaw];
desiredQuaternion=vxEulerToQuaternion(desiredEuler);

conjugate=[estimator.quaternion(1);-estimator.quaternion(2:4)];
quaternionError=vxQuaternionMultiply(conjugate,desiredQuaternion);
if quaternionError(1)<0, quaternionError=-quaternionError; end
attitudeError=2*quaternionError(2:4);

estimatedEuler=vxQuaternionToEuler(estimator.quaternion);
tiltCompensation=max(0.55,cos(estimatedEuler(1))*cos(estimatedEuler(2)));
totalThrust=configuration.vehicle.mass*(g+guidance.accelerationCommand(3))/tiltCompensation;
maximumTotalThrust=4*configuration.vehicle.thrustCoefficient*configuration.vehicle.maximumRotorSpeed^2;
totalThrust=vxClamp(totalThrust,0,maximumTotalThrust);

momentCommand=configuration.controller.attitudeGain.*attitudeError-...
    configuration.controller.rateGain.*estimator.bodyRate;

control.desiredEuler=desiredEuler;
control.desiredQuaternion=desiredQuaternion;
control.attitudeError=attitudeError;
control.totalThrust=totalThrust;
control.momentCommand=momentCommand;
control.requestedWrench=[totalThrust;momentCommand];
end
