function configuration = vxDefaultConfiguration(scenarioName)
%VXDEFAULTCONFIGURATION Synthetic AURORA-VX configuration.
if nargin < 1
    scenarioName = "combined";
end
scenarioName = lower(string(scenarioName));

configuration.meta.project = "AURORA-VX";
configuration.meta.version = "2.2.0-rc1";
configuration.meta.configurationId = "CFG-VX-2P2-HIL";
configuration.meta.missionId = "AURORA-MED-VX-021";
configuration.meta.classification = "PUBLIC / SYNTHETIC / NON-FLIGHT";
configuration.meta.coordinateFrame = "ENU world; body X forward, Y left, Z up";
configuration.meta.attitudeConvention = ...
    "Hamilton quaternion [w x y z], body-to-world rotation";

configuration.assurance.operationalEstimator = "AHRS_GNSS_BARO";
configuration.assurance.candidateEstimator = "ESKF15";
configuration.assurance.candidateEstimatorState = "QUALIFICATION_PENDING_NATIVE_MATLAB";
configuration.assurance.truthAllowedInControl = false;
configuration.assurance.releaseGateScenarios = ["nominal" "gnss" "rotor" "combined"];

configuration.runtime.baseSampleTime = 0.005;
configuration.runtime.duration = 145;
configuration.runtime.renderEvery = 8;
configuration.runtime.realTimeFactor = 6;
configuration.runtime.randomSeed = 260726;

configuration.software.attitudePeriod = 0.005;
configuration.software.positionPeriod = 0.020;
configuration.software.missionPeriod = 0.100;
configuration.software.telemetryPeriod = 0.050;
configuration.software.executionBudgetFraction = 0.70;
configuration.software.stackBudgetBytes = 32768;
configuration.software.ramBudgetBytes = 262144;
configuration.software.romBudgetBytes = 1048576;

configuration.environment.gravity = 9.80665;
configuration.environment.airDensity = 1.225;
configuration.environment.baseWind = [2.2; -1.0; 0.0];
configuration.environment.gustAmplitude = [1.6; 1.0; 0.28];
configuration.environment.gustFrequency = [0.06; 0.10; 0.16];
configuration.environment.ambientTemperature = 22;

configuration.mission.waypoints = [
      0,    0,  0;
      0,    0, 35;
    175,   75, 55;
    405,  175, 65;
    640,   45, 45;
    805,    0,  0
];
configuration.mission.alternateLanding = [550, 35, 0];
configuration.mission.acceptanceRadius = 9;
configuration.mission.maxHorizontalSpeed = 18;
configuration.mission.maxVerticalSpeed = 4.2;
configuration.mission.degradedHorizontalSpeed = 9.5;
configuration.mission.degradedVerticalSpeed = 2.8;
configuration.mission.landingHorizontalSpeed = 6.5;
configuration.mission.landingVerticalSpeed = 2.0;
configuration.mission.preflightDuration = 2.0;

configuration.vehicle.mass = 6.5;
configuration.vehicle.inertia = diag([0.23, 0.24, 0.39]);
configuration.vehicle.armLength = 0.34;
configuration.vehicle.maximumTilt = deg2rad(27);
configuration.vehicle.linearDrag = [1.05; 1.05; 1.55];
configuration.vehicle.rotationalDamping = [0.19; 0.19; 0.27];
configuration.vehicle.maximumBodyRate = deg2rad(180);
configuration.vehicle.maximumRotorSpeed = 900;
configuration.vehicle.thrustCoefficient = 34 / ...
    configuration.vehicle.maximumRotorSpeed^2;
configuration.vehicle.yawMomentPerThrust = 0.026;
configuration.vehicle.motorTimeConstant = 0.055;
configuration.vehicle.motorSlewRate = 3800;

configuration.controller.positionGain = [0.30; 0.30; 0.45];
configuration.controller.velocityGain = [1.18; 1.18; 1.52];
configuration.controller.attitudeGain = [4.7; 4.7; 2.6];
configuration.controller.rateGain = [1.02; 1.02; 0.70];
configuration.controller.allocatorRegularisation = 0.02;
configuration.controller.wrenchWeight = diag([4.0, 3.0, 3.0, 0.7]);

configuration.sensors.imuRate = 200;
configuration.sensors.gnssRate = 10;
configuration.sensors.barometerRate = 25;
configuration.sensors.magnetometerRate = 50;
configuration.sensors.rpmRate = 100;
configuration.sensors.attitudeReferenceRate = 100;
configuration.sensors.attitudeReferenceNoise = deg2rad(0.25);
configuration.sensors.gnssPositionNoise = 0.55;
configuration.sensors.gnssVelocityNoise = 0.12;
configuration.sensors.accelerometerNoise = 0.035;
configuration.sensors.gyroscopeNoise = deg2rad(0.09);
configuration.sensors.barometerNoise = 0.22;
configuration.sensors.magnetometerYawNoise = deg2rad(0.7);
configuration.sensors.rpmNoise = 7;
configuration.sensors.gyroscopeBiasTruth = deg2rad([0.03;-0.02;0.05]);
configuration.sensors.accelerometerBiasTruth = [0.018;-0.012;0.022];

configuration.estimator.initialPositionStd = 0.75;
configuration.estimator.initialVelocityStd = 0.25;
configuration.estimator.initialAttitudeStd = deg2rad(1.5);
configuration.estimator.initialGyroBiasStd = deg2rad(0.12);
configuration.estimator.initialAccelBiasStd = 0.05;
configuration.estimator.gyroNoiseDensity = deg2rad(0.11);
configuration.estimator.accelNoiseDensity = 0.055;
configuration.estimator.gyroBiasRandomWalk = deg2rad(0.006);
configuration.estimator.accelBiasRandomWalk = 0.0025;
configuration.estimator.gnssPositionStd = configuration.sensors.gnssPositionNoise;
configuration.estimator.gnssVelocityStd = configuration.sensors.gnssVelocityNoise;
configuration.estimator.barometerStd = configuration.sensors.barometerNoise;
configuration.estimator.magnetometerYawStd = configuration.sensors.magnetometerYawNoise;
configuration.estimator.gnssMaximumAge = 0.25;
configuration.estimator.barometerMaximumAge = 0.12;
configuration.estimator.magnetometerMaximumAge = 0.08;
configuration.estimator.innovationGateSigma = 5;

configuration.operationalEstimator.attitudeCorrectionGain = 0.15;
configuration.operationalEstimator.gnssPositionCorrection = 0.38;
configuration.operationalEstimator.gnssVelocityCorrection = 0.55;
configuration.operationalEstimator.barometerCorrection = 0.10;
configuration.operationalEstimator.minimumUncertainty = 0.35;
configuration.operationalEstimator.uncertaintyGrowth = 0.12;

configuration.health.rotorLowPassAlpha = 0.965;
configuration.health.rotorDetectionThreshold = 0.84;
configuration.health.rotorRecoveryThreshold = 0.90;
configuration.health.rotorConfirmationTime = 0.55;
configuration.health.rotorMinimumCommandSpeed = 320;
configuration.health.commandSettledRate = 1200;
configuration.health.navigationUncertaintyWarning = 8.0;

configuration.battery.capacityAh = 12;
configuration.battery.initialSOC = 0.94;
configuration.battery.reserveSOC = 0.20;
configuration.battery.seriesResistance = 0.070;
configuration.battery.polarisationResistance = 0.040;
configuration.battery.polarisationCapacitance = 1800;
configuration.battery.thermalCapacity = 850;
configuration.battery.thermalResistance = 2.2;
configuration.battery.avionicsPower = 34;
configuration.battery.propulsionPowerCoefficient = 3.95;

configuration.faults.gnss.enabled = false;
configuration.faults.gnss.startTime = 24;
configuration.faults.gnss.duration = 14;
configuration.faults.rotor.enabled = false;
configuration.faults.rotor.startTime = 45;
configuration.faults.rotor.index = 3;
configuration.faults.rotor.effectiveness = 0.78;
configuration.faults.energy.enabled = false;
configuration.faults.energy.startTime = 38;
configuration.faults.energy.additionalResistance = 0.11;

switch scenarioName
    case "nominal"
        configuration.meta.scenario = "Nominal qualification mission";
    case "gnss"
        configuration.meta.scenario = "GNSS-denied navigation mission";
        configuration.faults.gnss.enabled = true;
    case "rotor"
        configuration.meta.scenario = "Rotor-effectiveness degradation mission";
        configuration.faults.rotor.enabled = true;
    case "energy"
        configuration.meta.scenario = "Energy-margin diversion mission";
        configuration.faults.energy.enabled = true;
        configuration.battery.initialSOC = 0.35;
    otherwise
        configuration.meta.scenario = "Combined navigation and propulsion fault mission";
        configuration.faults.gnss.enabled = true;
        configuration.faults.rotor.enabled = true;
end
end
