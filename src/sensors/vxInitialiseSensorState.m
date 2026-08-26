function sensorState = vxInitialiseSensorState()
%VXINITIALISESENSORSTATE Initialise timestamps and sequence numbers.
names = {'imu','gnss','barometer','magnetometer','rpm','attitude'};
for index=1:numel(names)
    sensorState.(names{index}).sequence=uint32(0);
    sensorState.(names{index}).lastTime=-inf;
end
sensorState.lastGnssPosition=zeros(3,1);
sensorState.lastGnssVelocity=zeros(3,1);
sensorState.lastBarometerAltitude=0;
sensorState.lastMagnetometerYaw=0;
sensorState.lastRPM=zeros(4,1);
sensorState.lastAttitudeQuaternion=[1;0;0;0];
end
