function [estimator,diagnostic] = vxEstimatorStep(estimator,sensors,configuration,time)
%VXESTIMATORSTEP Fifteen-state multiplicative error-state EKF.

dt=configuration.runtime.baseSampleTime;
c=configuration.estimator;
gravityVector=[0;0;-configuration.environment.gravity];

omega=sensors.IMU.AngularRateBody-estimator.gyroscopeBias;
specificForce=sensors.IMU.SpecificForceBody-estimator.accelerometerBias;

estimator.quaternion=vxQuaternionIntegrate(estimator.quaternion,omega,dt);
R=vxQuaternionToDCM(estimator.quaternion);
accelerationWorld=R*specificForce+gravityVector;
estimator.position=estimator.position+estimator.velocity*dt+0.5*accelerationWorld*dt^2;
estimator.velocity=estimator.velocity+accelerationWorld*dt;
estimator.bodyRate=omega;

F=zeros(15);
F(1:3,4:6)=eye(3);
F(4:6,7:9)=-R*vxSkew(specificForce);
F(4:6,13:15)=-R;
F(7:9,7:9)=-vxSkew(omega);
F(7:9,10:12)=-eye(3);
Phi=eye(15)+F*dt;

Q=zeros(15);
Q(4:6,4:6)=c.accelNoiseDensity^2*eye(3);
Q(7:9,7:9)=c.gyroNoiseDensity^2*eye(3);
Q(10:12,10:12)=c.gyroBiasRandomWalk^2*eye(3);
Q(13:15,13:15)=c.accelBiasRandomWalk^2*eye(3);
estimator.covariance=Phi*estimator.covariance*Phi.'+Q*dt;
estimator.covariance=0.5*(estimator.covariance+estimator.covariance.');

accepted=struct('GNSSPosition',false,'GNSSVelocity',false,'Barometer',false,'Magnetometer',false);

if sensors.GNSS.NewSample && sensors.GNSS.Valid && sensors.GNSS.Age<=c.gnssMaximumAge
    H=zeros(3,15); H(:,1:3)=eye(3);
    [estimator,accepted.GNSSPosition,nis]=measurementUpdate(estimator,...
        sensors.GNSS.PositionENU-estimator.position,H,c.gnssPositionStd^2*eye(3),c.innovationGateSigma);
    estimator.innovationStatistics.GNSSPosition=nis;

    H=zeros(3,15); H(:,4:6)=eye(3);
    [estimator,accepted.GNSSVelocity,nis]=measurementUpdate(estimator,...
        sensors.GNSS.VelocityENU-estimator.velocity,H,c.gnssVelocityStd^2*eye(3),c.innovationGateSigma);
    estimator.innovationStatistics.GNSSVelocity=nis;
    if accepted.GNSSPosition || accepted.GNSSVelocity, estimator.lastAcceptedGNSS=time; end
end

if sensors.Barometer.NewSample && sensors.Barometer.Valid && sensors.Barometer.Age<=c.barometerMaximumAge
    H=zeros(1,15); H(3)=1;
    [estimator,accepted.Barometer,nis]=measurementUpdate(estimator,...
        sensors.Barometer.Altitude-estimator.position(3),H,c.barometerStd^2,c.innovationGateSigma);
    estimator.innovationStatistics.Barometer=nis;
end

if sensors.Magnetometer.NewSample && sensors.Magnetometer.Valid && sensors.Magnetometer.Age<=c.magnetometerMaximumAge
    euler=vxQuaternionToEuler(estimator.quaternion);
    H=zeros(1,15); H(9)=1;
    [estimator,accepted.Magnetometer,nis]=measurementUpdate(estimator,...
        vxWrapToPi(sensors.Magnetometer.Yaw-euler(3)),H,c.magnetometerYawStd^2,c.innovationGateSigma);
    estimator.innovationStatistics.Magnetometer=nis;
end

estimator.positionUncertainty=sqrt(max(0,trace(estimator.covariance(1:3,1:3))));
if time<2
    estimator.navigationMode="INITIALISING";
elseif time-estimator.lastAcceptedGNSS>1
    estimator.navigationMode="GNSS_DENIED";
elseif estimator.positionUncertainty>configuration.health.navigationUncertaintyWarning
    estimator.navigationMode="DEGRADED";
else
    estimator.navigationMode="NOMINAL";
end

diagnostic.Accepted=accepted;
diagnostic.AccelerationWorld=accelerationWorld;
diagnostic.CovarianceTrace=trace(estimator.covariance);
diagnostic.QuaternionNorm=norm(estimator.quaternion);
end

function [estimator,accepted,nis]=measurementUpdate(estimator,innovation,H,R,gateSigma)
innovation=innovation(:);
S=H*estimator.covariance*H.'+R;
nis=innovation.'*(S\innovation);
gate=(gateSigma^2)*numel(innovation);
accepted=isfinite(nis) && nis<=gate;
if ~accepted
    estimator.lastRejectedMeasurement=sprintf('NIS %.3f exceeded gate %.3f',nis,gate);
    return;
end
K=estimator.covariance*H.'/S;
dx=K*innovation;
estimator.position=estimator.position+dx(1:3);
estimator.velocity=estimator.velocity+dx(4:6);
dq=vxSmallAngleQuaternion(dx(7:9));
estimator.quaternion=vxQuaternionNormalise(vxQuaternionMultiply(estimator.quaternion,dq));
estimator.gyroscopeBias=estimator.gyroscopeBias+dx(10:12);
estimator.accelerometerBias=estimator.accelerometerBias+dx(13:15);
I=eye(15);
A=I-K*H;
estimator.covariance=A*estimator.covariance*A.'+K*R*K.';
estimator.covariance=0.5*(estimator.covariance+estimator.covariance.');
end
