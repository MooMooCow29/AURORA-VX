function estimator = vxInitialiseEstimator(configuration)
%VXINITIALISEESTIMATOR Initialise 15-state error-state navigation filter.
estimator.position=configuration.mission.waypoints(1,:).';
estimator.velocity=zeros(3,1);
estimator.quaternion=[1;0;0;0];
estimator.gyroscopeBias=zeros(3,1);
estimator.accelerometerBias=zeros(3,1);
estimator.bodyRate=zeros(3,1);

sigma=[
configuration.estimator.initialPositionStd*ones(3,1);
configuration.estimator.initialVelocityStd*ones(3,1);
configuration.estimator.initialAttitudeStd*ones(3,1);
configuration.estimator.initialGyroBiasStd*ones(3,1);
configuration.estimator.initialAccelBiasStd*ones(3,1)];
estimator.covariance=diag(sigma.^2);
estimator.positionUncertainty=sqrt(trace(estimator.covariance(1:3,1:3)));
estimator.navigationMode="INITIALISING";
estimator.lastAcceptedGNSS=-inf;
estimator.lastRejectedMeasurement="";
estimator.innovationStatistics=struct('GNSSPosition',0,'GNSSVelocity',0,'Barometer',0,'Magnetometer',0);
end
