function [sensors,sensorState] = vxSensorModel(plant,sensorState,configuration,time)
%VXSENSORMODEL Multirate sensor model with timestamps and validity.

s=configuration.sensors;
dt=configuration.runtime.baseSampleTime;
R=vxQuaternionToDCM(plant.quaternion);
gravityVector=[0;0;-configuration.environment.gravity];

specificForceBody=R.'*(plant.accelerationWorld-gravityVector);
specificForceBody=specificForceBody+s.accelerometerBiasTruth+s.accelerometerNoise*randn(3,1);
angularRate=plant.bodyRate+s.gyroscopeBiasTruth+s.gyroscopeNoise*randn(3,1);

[sensors.IMU.NewSample,sensorState.imu.lastTime]=sampleDue(time,sensorState.imu.lastTime,s.imuRate,dt);
if sensors.IMU.NewSample, sensorState.imu.sequence=sensorState.imu.sequence+1; end
sensors.IMU.Timestamp=time;
sensors.IMU.Sequence=sensorState.imu.sequence;
sensors.IMU.Valid=true;
sensors.IMU.SpecificForceBody=specificForceBody;
sensors.IMU.AngularRateBody=angularRate;

gnssFault=configuration.faults.gnss.enabled && ...
    time>=configuration.faults.gnss.startTime && ...
    time<=configuration.faults.gnss.startTime+configuration.faults.gnss.duration;
[gnssDue,sensorState.gnss.lastTime]=sampleDue(time,sensorState.gnss.lastTime,s.gnssRate,dt);
if gnssDue
    sensorState.gnss.sequence=sensorState.gnss.sequence+1;
    sensorState.lastGnssPosition=plant.position+s.gnssPositionNoise*randn(3,1);
    sensorState.lastGnssVelocity=plant.velocity+s.gnssVelocityNoise*randn(3,1);
end
sensors.GNSS.NewSample=gnssDue && ~gnssFault;
sensors.GNSS.Timestamp=sensorState.gnss.lastTime;
sensors.GNSS.Sequence=sensorState.gnss.sequence;
sensors.GNSS.Valid=~gnssFault;
sensors.GNSS.PositionENU=sensorState.lastGnssPosition;
sensors.GNSS.VelocityENU=sensorState.lastGnssVelocity;
sensors.GNSS.Age=max(0,time-sensorState.gnss.lastTime);

[baroDue,sensorState.barometer.lastTime]=sampleDue(time,sensorState.barometer.lastTime,s.barometerRate,dt);
if baroDue
    sensorState.barometer.sequence=sensorState.barometer.sequence+1;
    sensorState.lastBarometerAltitude=plant.position(3)+s.barometerNoise*randn;
end
sensors.Barometer.NewSample=baroDue;
sensors.Barometer.Timestamp=sensorState.barometer.lastTime;
sensors.Barometer.Sequence=sensorState.barometer.sequence;
sensors.Barometer.Valid=true;
sensors.Barometer.Altitude=sensorState.lastBarometerAltitude;
sensors.Barometer.Age=max(0,time-sensorState.barometer.lastTime);

[magDue,sensorState.magnetometer.lastTime]=sampleDue(time,sensorState.magnetometer.lastTime,s.magnetometerRate,dt);
if magDue
    sensorState.magnetometer.sequence=sensorState.magnetometer.sequence+1;
    euler=vxQuaternionToEuler(plant.quaternion);
    sensorState.lastMagnetometerYaw=vxWrapToPi(euler(3)+s.magnetometerYawNoise*randn);
end
sensors.Magnetometer.NewSample=magDue;
sensors.Magnetometer.Timestamp=sensorState.magnetometer.lastTime;
sensors.Magnetometer.Sequence=sensorState.magnetometer.sequence;
sensors.Magnetometer.Valid=true;
sensors.Magnetometer.Yaw=sensorState.lastMagnetometerYaw;
sensors.Magnetometer.Age=max(0,time-sensorState.magnetometer.lastTime);

effectiveness=ones(4,1);
if configuration.faults.rotor.enabled && time>=configuration.faults.rotor.startTime
    effectiveness(configuration.faults.rotor.index)=configuration.faults.rotor.effectiveness;
end
effectiveRotorSpeed=plant.motorSpeed.*sqrt(effectiveness);

[rpmDue,sensorState.rpm.lastTime]=sampleDue(time,sensorState.rpm.lastTime,s.rpmRate,dt);
if rpmDue
    sensorState.rpm.sequence=sensorState.rpm.sequence+1;
    sensorState.lastRPM=effectiveRotorSpeed+s.rpmNoise*randn(4,1);
end
sensors.Propulsion.NewSample=rpmDue;
sensors.Propulsion.Timestamp=sensorState.rpm.lastTime;
sensors.Propulsion.Sequence=sensorState.rpm.sequence;
sensors.Propulsion.Valid=true;
sensors.Propulsion.RotorSpeed=max(0,sensorState.lastRPM);
sensors.Propulsion.Age=max(0,time-sensorState.rpm.lastTime);

[attitudeDue,sensorState.attitude.lastTime]=sampleDue( ...
    time,sensorState.attitude.lastTime,s.attitudeReferenceRate,dt);
if attitudeDue
    sensorState.attitude.sequence=sensorState.attitude.sequence+1;
    attitudeNoise=s.attitudeReferenceNoise*randn(3,1);
    noiseQuaternion=vxEulerToQuaternion(attitudeNoise);
    sensorState.lastAttitudeQuaternion=vxQuaternionNormalise( ...
        vxQuaternionMultiply(plant.quaternion,noiseQuaternion));
end
sensors.AttitudeReference.NewSample=attitudeDue;
sensors.AttitudeReference.Timestamp=sensorState.attitude.lastTime;
sensors.AttitudeReference.Sequence=sensorState.attitude.sequence;
sensors.AttitudeReference.Valid=true;
sensors.AttitudeReference.Quaternion=sensorState.lastAttitudeQuaternion;
sensors.AttitudeReference.Age=max(0,time-sensorState.attitude.lastTime);
end

function [due,lastTime]=sampleDue(time,lastTime,rate,baseDt)
period=1/rate;
due=~isfinite(lastTime) || time-lastTime>=period-0.5*baseDt;
if due, lastTime=time; end
end
