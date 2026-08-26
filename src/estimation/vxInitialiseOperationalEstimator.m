function estimator = vxInitialiseOperationalEstimator(configuration)
%VXINITIALISEOPERATIONALESTIMATOR Initialise the validated-control estimator.
%
% The operational estimator uses a noisy AHRS attitude-reference measurement
% plus GNSS/barometer corrections. The experimental 15-state ESKF runs in
% shadow mode until its performance is validated.

estimator.position=configuration.mission.waypoints(1,:).';
estimator.velocity=zeros(3,1);
estimator.quaternion=[1;0;0;0];
estimator.bodyRate=zeros(3,1);
estimator.gyroscopeBias=zeros(3,1);
estimator.accelerometerBias=zeros(3,1);
estimator.positionUncertainty=configuration.operationalEstimator.minimumUncertainty;
estimator.navigationMode="INITIALISING";
estimator.lastAcceptedGNSS=-inf;
end
