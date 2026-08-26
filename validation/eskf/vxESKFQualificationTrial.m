function result = vxESKFQualificationTrial(seed)
%VXESKFQUALIFICATIONTRIAL Execute one repeatable ESKF qualification trial.

rng(seed,'twister');
configuration=vxDefaultConfiguration("nominal");
configuration.runtime.baseSampleTime=0.02;
configuration.estimator.innovationGateSigma=5;
dt=configuration.runtime.baseSampleTime;
duration=45;

[p0,v0,~,q0,~]=vxESKFQualificationTruth(0);
estimator=vxInitialiseEstimator(configuration);
estimator.position=p0+0.7*randn(3,1);
estimator.velocity=v0+0.2*randn(3,1);
estimator.quaternion=vxQuaternionNormalise(vxQuaternionMultiply( ...
    q0,vxSmallAngleQuaternion(deg2rad(1.2)*randn(3,1))));

gyroBiasTruth=deg2rad(0.08)*randn(3,1);
accelBiasTruth=0.035*randn(3,1);
outageStart=18+10*rand;
outageDuration=10+7*rand;
outageEnd=outageStart+outageDuration;

numberOfSteps=floor(duration/dt)+1;
positionError=zeros(numberOfSteps,1);
attitudeError=zeros(numberOfSteps,1);
positionNEES=zeros(numberOfSteps,1);
outageMask=false(numberOfSteps,1);
recoveryTime=NaN;
nis3=[]; nis1=[];
diverged=false;
lastIndex=0;
outlierAttempts=0;
outlierRejected=0;
nominalAttempts=0;
nominalAccepted=0;

for index=1:numberOfSteps
    lastIndex=index;
    time=(index-1)*dt;
    [position,velocity,acceleration,quaternion,bodyRate]= ...
        vxESKFQualificationTruth(time);
    rotation=vxQuaternionToDCM(quaternion);
    specificForce=rotation.'*(acceleration-[0;0;-configuration.environment.gravity]);

    sensors.IMU.AngularRateBody=bodyRate+gyroBiasTruth+deg2rad(0.09)*randn(3,1);
    sensors.IMU.SpecificForceBody=specificForce+accelBiasTruth+0.035*randn(3,1);
    sensors.IMU.Valid=true;
    sensors.IMU.NewSample=true;
    sensors.IMU.Timestamp=time;

    sensors.Barometer.NewSample=mod(index-1,2)==0;
    sensors.Barometer.Valid=true;
    sensors.Barometer.Age=0;
    sensors.Barometer.Altitude=position(3)+0.22*randn;

    sensors.Magnetometer.NewSample=mod(index-1,2)==0;
    sensors.Magnetometer.Valid=true;
    sensors.Magnetometer.Age=0;
    truthEuler=vxQuaternionToEuler(quaternion);
    sensors.Magnetometer.Yaw=vxWrapToPi(truthEuler(3)+deg2rad(0.7)*randn);

    inOutage=time>=outageStart && time<=outageEnd;
    sensors.GNSS.NewSample=mod(index-1,5)==0 && ~inOutage;
    sensors.GNSS.Valid=~inOutage;
    sensors.GNSS.Age=0;
    sensors.GNSS.PositionENU=position+0.55*randn(3,1);
    sensors.GNSS.VelocityENU=velocity+0.12*randn(3,1);
    isOutlier=false;
    if sensors.GNSS.NewSample
        isOutlier=rand<0.03;
        if isOutlier
            direction=randn(3,1); direction=direction/norm(direction);
            sensors.GNSS.PositionENU=sensors.GNSS.PositionENU+direction*(12+16*rand);
            sensors.GNSS.VelocityENU=sensors.GNSS.VelocityENU+2.0*randn(3,1);
            outlierAttempts=outlierAttempts+2;
        else
            nominalAttempts=nominalAttempts+2;
        end
    end

    [estimator,diagnostic]=vxEstimatorStep(estimator,sensors,configuration,time);
    if sensors.GNSS.NewSample
        if isOutlier
            outlierRejected=outlierRejected+~diagnostic.Accepted.GNSSPosition+ ...
                ~diagnostic.Accepted.GNSSVelocity;
        else
            nominalAccepted=nominalAccepted+diagnostic.Accepted.GNSSPosition+ ...
                diagnostic.Accepted.GNSSVelocity;
        end
    end
    if sensors.GNSS.NewSample
        nis3(end+1,1)=estimator.innovationStatistics.GNSSPosition; %#ok<AGROW>
        nis3(end+1,1)=estimator.innovationStatistics.GNSSVelocity; %#ok<AGROW>
    end
    if sensors.Barometer.NewSample
        nis1(end+1,1)=estimator.innovationStatistics.Barometer; %#ok<AGROW>
    end
    if sensors.Magnetometer.NewSample
        nis1(end+1,1)=estimator.innovationStatistics.Magnetometer; %#ok<AGROW>
    end

    deltaQuaternion=vxQuaternionMultiply( ...
        [estimator.quaternion(1);-estimator.quaternion(2:4)],quaternion);
    attitudeError(index)=2*atan2(norm(deltaQuaternion(2:4)),abs(deltaQuaternion(1)));
    positionDelta=estimator.position-position;
    positionError(index)=norm(positionDelta);
    positionNEES(index)=positionDelta.'*(estimator.covariance(1:3,1:3)\positionDelta);
    outageMask(index)=inOutage;

    if time>outageEnd && isnan(recoveryTime) && positionError(index)<2
        recoveryTime=time-outageEnd;
    end
    if any(~isfinite(estimator.position)) || any(~isfinite(estimator.covariance),'all') || ...
            positionError(index)>100 || diagnostic.QuaternionNorm<0.99
        diverged=true;
        break;
    end
end

positionError=positionError(1:lastIndex);
attitudeError=attitudeError(1:lastIndex);
positionNEES=positionNEES(1:lastIndex);
outageMask=outageMask(1:lastIndex);
if isnan(recoveryTime), recoveryTime=inf; end
if any(outageMask)
    maximumOutageError=max(positionError(outageMask));
else
    maximumOutageError=0;
end

result=struct;
result.Seed=seed;
result.Diverged=diverged;
result.StepsCompleted=lastIndex;
result.OutageStart_s=outageStart;
result.OutageDuration_s=outageDuration;
result.PositionRMSE_m=sqrt(mean(positionError.^2));
result.AttitudeRMSE_deg=rad2deg(sqrt(mean(attitudeError.^2)));
result.MaxOutageError_m=maximumOutageError;
result.FinalPositionError_m=positionError(end);
result.RecoveryTime_s=recoveryTime;
result.PositionNEESMean=mean(positionNEES(isfinite(positionNEES)));
result.NIS3Mean=mean(nis3(isfinite(nis3)));
result.NIS1Mean=mean(nis1(isfinite(nis1)));
result.GyroBiasError_deg_s=norm(rad2deg(estimator.gyroscopeBias-gyroBiasTruth));
result.AccelBiasError_mps2=norm(estimator.accelerometerBias-accelBiasTruth);
result.OutlierAttempts=outlierAttempts;
result.OutlierRejected=outlierRejected;
result.NominalGNSSAttempts=nominalAttempts;
result.NominalGNSSAccepted=nominalAccepted;
end
