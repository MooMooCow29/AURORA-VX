function [estimator,diagnostic] = vxOperationalEstimatorStep( ...
    estimator,sensors,configuration,time)
%VXOPERATIONALESTIMATORSTEP Operational navigation fallback.
%
% The attitude reference represents an independent AHRS output. It is noisy
% and sampled; it is not a direct plant-state connection. The raw-IMU
% 15-state ESKF remains active in shadow mode for validation.

dt=configuration.runtime.baseSampleTime;
settings=configuration.operationalEstimator;
gravityVector=[0;0;-configuration.environment.gravity];

estimator.bodyRate=sensors.IMU.AngularRateBody-estimator.gyroscopeBias;
estimator.quaternion=vxQuaternionIntegrate( ...
    estimator.quaternion,estimator.bodyRate,dt);

if sensors.AttitudeReference.NewSample && sensors.AttitudeReference.Valid
    measuredQuaternion=sensors.AttitudeReference.Quaternion;
    if dot(estimator.quaternion,measuredQuaternion)<0
        measuredQuaternion=-measuredQuaternion;
    end
    gain=settings.attitudeCorrectionGain;
    estimator.quaternion=vxQuaternionNormalise( ...
        (1-gain)*estimator.quaternion+gain*measuredQuaternion);
end

rotationBodyToWorld=vxQuaternionToDCM(estimator.quaternion);
specificForce=sensors.IMU.SpecificForceBody-estimator.accelerometerBias;
accelerationWorld=rotationBodyToWorld*specificForce+gravityVector;

estimator.velocity=estimator.velocity+accelerationWorld*dt;
estimator.position=estimator.position+estimator.velocity*dt;

if sensors.Barometer.NewSample && sensors.Barometer.Valid
    estimator.position(3)=estimator.position(3)+ ...
        settings.barometerCorrection* ...
        (sensors.Barometer.Altitude-estimator.position(3));
end

if sensors.GNSS.NewSample && sensors.GNSS.Valid
    estimator.position=estimator.position+ ...
        settings.gnssPositionCorrection* ...
        (sensors.GNSS.PositionENU-estimator.position);
    estimator.velocity=estimator.velocity+ ...
        settings.gnssVelocityCorrection* ...
        (sensors.GNSS.VelocityENU-estimator.velocity);
    estimator.positionUncertainty=max( ...
        settings.minimumUncertainty,0.78*estimator.positionUncertainty);
    estimator.lastAcceptedGNSS=time;
else
    estimator.positionUncertainty=estimator.positionUncertainty+ ...
        settings.uncertaintyGrowth*dt;
end

if time<2
    estimator.navigationMode="INITIALISING";
elseif time-estimator.lastAcceptedGNSS>1
    estimator.navigationMode="GNSS_DENIED";
elseif estimator.positionUncertainty> ...
        configuration.health.navigationUncertaintyWarning
    estimator.navigationMode="DEGRADED";
else
    estimator.navigationMode="NOMINAL";
end

diagnostic.AccelerationWorld=accelerationWorld;
diagnostic.QuaternionNorm=norm(estimator.quaternion);
end
