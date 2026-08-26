function interfaces = define_AURORA_VX_interfaces()
%DEFINE_AURORA_VX_INTERFACES Create typed Simulink bus objects in memory.

interfaces=struct;
interfaces.AURORA_VX_IMUBus=createBus([
    element("Timestamp","double",1,"s","Sensor sample time")
    element("Sequence","uint32",1,"","Monotonic sample counter")
    element("Valid","boolean",1,"","Validity flag")
    element("NewSample","boolean",1,"","True on update tick")
    element("SpecificForceBody","double",[3 1],"m/s^2","Body specific force")
    element("AngularRateBody","double",[3 1],"rad/s","Body angular rate")
],"Inertial measurement interface");

interfaces.AURORA_VX_GNSSBus=createBus([
    element("Timestamp","double",1,"s","Sensor sample time")
    element("Sequence","uint32",1,"","Monotonic sample counter")
    element("Valid","boolean",1,"","Fix validity")
    element("NewSample","boolean",1,"","True on update tick")
    element("PositionENU","double",[3 1],"m","ENU position")
    element("VelocityENU","double",[3 1],"m/s","ENU velocity")
    element("Age","double",1,"s","Age of most recent generated sample")
],"GNSS navigation interface");

interfaces.AURORA_VX_BarometerBus=createBus([
    element("Timestamp","double",1,"s","Sensor sample time")
    element("Sequence","uint32",1,"","Monotonic sample counter")
    element("Valid","boolean",1,"","Validity flag")
    element("NewSample","boolean",1,"","True on update tick")
    element("Altitude","double",1,"m","Altitude above test datum")
    element("Age","double",1,"s","Sample age")
],"Barometric altitude interface");

interfaces.AURORA_VX_MagnetometerBus=createBus([
    element("Timestamp","double",1,"s","Sensor sample time")
    element("Sequence","uint32",1,"","Monotonic sample counter")
    element("Valid","boolean",1,"","Validity flag")
    element("NewSample","boolean",1,"","True on update tick")
    element("Yaw","double",1,"rad","Derived magnetic yaw")
    element("Age","double",1,"s","Sample age")
],"Magnetometer interface");

interfaces.AURORA_VX_AttitudeReferenceBus=createBus([
    element("Timestamp","double",1,"s","Sensor sample time")
    element("Sequence","uint32",1,"","Monotonic sample counter")
    element("Valid","boolean",1,"","Validity flag")
    element("NewSample","boolean",1,"","True on update tick")
    element("Quaternion","double",[4 1],"","Noisy AHRS body-to-world attitude")
    element("Age","double",1,"s","Sample age")
],"Operational attitude-reference interface");

interfaces.AURORA_VX_PropulsionSensorBus=createBus([
    element("Timestamp","double",1,"s","Sensor sample time")
    element("Sequence","uint32",1,"","Monotonic sample counter")
    element("Valid","boolean",1,"","Validity flag")
    element("NewSample","boolean",1,"","True on update tick")
    element("RotorSpeed","double",[4 1],"rad/s","Measured rotor speed")
    element("Age","double",1,"s","Sample age")
],"Propulsion sensor interface");

interfaces.AURORA_VX_SensorBus=createBus([
    element("IMU","Bus: AURORA_VX_IMUBus",1,"","IMU interface")
    element("GNSS","Bus: AURORA_VX_GNSSBus",1,"","GNSS interface")
    element("Barometer","Bus: AURORA_VX_BarometerBus",1,"","Barometer interface")
    element("Magnetometer","Bus: AURORA_VX_MagnetometerBus",1,"","Magnetometer interface")
    element("Propulsion","Bus: AURORA_VX_PropulsionSensorBus",1,"","Propulsion interface")
    element("AttitudeReference","Bus: AURORA_VX_AttitudeReferenceBus",1,"","Operational AHRS interface")
],"Complete sensor interface");

interfaces.AURORA_VX_StateEstimateBus=createBus([
    element("Timestamp","double",1,"s","Estimate time")
    element("PositionENU","double",[3 1],"m","Estimated position")
    element("VelocityENU","double",[3 1],"m/s","Estimated velocity")
    element("Quaternion","double",[4 1],"","Body-to-world quaternion")
    element("BodyRate","double",[3 1],"rad/s","Estimated body rate")
    element("GyroscopeBias","double",[3 1],"rad/s","Estimated gyro bias")
    element("AccelerometerBias","double",[3 1],"m/s^2","Estimated accelerometer bias")
    element("PositionUncertainty","double",1,"m","Position covariance metric")
    element("Valid","boolean",1,"","Estimate validity")
],"Navigation estimate interface");

interfaces.AURORA_VX_GuidanceBus=createBus([
    element("TargetPositionENU","double",[3 1],"m","Current target")
    element("VelocityCommandENU","double",[3 1],"m/s","Velocity command")
    element("AccelerationCommandENU","double",[3 1],"m/s^2","Acceleration command")
    element("YawCommand","double",1,"rad","Yaw command")
    element("Valid","boolean",1,"","Command validity")
],"Guidance interface");

interfaces.AURORA_VX_ActuatorBus=createBus([
    element("Timestamp","double",1,"s","Command time")
    element("Sequence","uint32",1,"","Command sequence")
    element("MotorSpeedCommand","double",[4 1],"rad/s","Rotor-speed command")
    element("ThrustCommand","double",[4 1],"N","Rotor thrust command")
    element("Saturated","boolean",[4 1],"","Per-channel saturation")
],"Actuator command interface");

interfaces.AURORA_VX_HealthBus=createBus([
    element("GNSSAvailable","boolean",1,"","GNSS availability")
    element("RotorConfirmed","boolean",1,"","Confirmed rotor degradation")
    element("RotorIndex","uint8",1,"","Isolated rotor number")
    element("RotorEffectiveness","double",[4 1],"","Estimated effectiveness")
    element("NavigationUncertainty","double",1,"m","Navigation uncertainty")
    element("EnergyReserve","double",1,"","Battery reserve fraction")
],"System health interface");
end

function bus=createBus(elements,description)
bus=Simulink.Bus;
bus.Description=description;
bus.DataScope='Auto';
bus.Alignment=-1;
bus.Elements=elements;
end

function output=element(name,dataType,dimensions,unit,description)
output=Simulink.BusElement;
output.Name=name;
output.DataType=dataType;
output.Dimensions=dimensions;
output.Unit=unit;
output.Description=description;
output.Complexity='real';
output.Min=[];
output.Max=[];
end
