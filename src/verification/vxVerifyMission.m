function verification = vxVerifyMission(result)
%VXVERIFYMISSION Evaluate traceable AURORA-VX requirements.
log=result.Log;
configuration=result.Configuration;
positionError=vecnorm(log.truePosition-log.estimatedPosition,2,2);
gnssDeniedMask=~log.gnssValid;
cruiseMask=log.truePosition(:,3)>20 & log.target(:,3)>20 & abs(log.trueVelocity(:,3))<0.8;

if any(gnssDeniedMask), maximumDeniedError=max(positionError(gnssDeniedMask)); else, maximumDeniedError=0; end
if any(cruiseMask)
    altitudeRms=sqrt(mean((log.target(cruiseMask,3)-log.truePosition(cruiseMask,3)).^2));
else
    altitudeRms=NaN;
end

if configuration.faults.rotor.enabled && ~isnan(result.FinalHealth.rotorDetectionTime)
    rotorDetectionLatency=result.FinalHealth.rotorDetectionTime-configuration.faults.rotor.startTime;
elseif configuration.faults.rotor.enabled
    rotorDetectionLatency=inf;
else
    rotorDetectionLatency=0;
end

quaternionNormError=max(abs(log.quaternionNorm-1));
maximumWrenchResidual=max(vecnorm(log.wrenchResidual,2,2));
finalSOC=log.soc(end);
meanSaturation=mean(log.saturationFraction);
covarianceFinite=all(isfinite(log.covarianceTrace)) && all(log.covarianceTrace>=0);
safeOutcome=result.MissionComplete && log.truePosition(end,3)<1.5 && norm(log.trueVelocity(end,:))<3;

requirementId=["SYS-CTL-020";"SYS-NAV-010";"SYS-SAF-030";"SYS-ENG-040";...
    "SWR-EST-111";"SWR-CTL-320";"SYS-SAF-031";"SYS-NUM-050"];
requirement=["Established-cruise altitude RMS error";...
    "Maximum estimation error during GNSS denial";...
    "Rotor degradation detection latency";"Final battery reserve";...
    "Estimator covariance remains finite and non-negative";...
    "Maximum achieved-wrench residual";...
    "Mission ends in a controlled safe state";...
    "Maximum quaternion normalisation error"];
limit=["< 6.0 m";"< 18.0 m";"< 2.0 s";...
    sprintf("> %.0f %%",100*configuration.battery.reserveSOC);...
    "Boolean pass";"< 18.0 wrench units";"Boolean pass";"< 1e-8"];
measured=[sprintf("%.4f m",altitudeRms);sprintf("%.4f m",maximumDeniedError);...
    sprintf("%.4f s",rotorDetectionLatency);sprintf("%.2f %%",100*finalSOC);...
    string(covarianceFinite);sprintf("%.4f",maximumWrenchResidual);...
    string(safeOutcome);sprintf("%.3e",quaternionNormError)];
pass=[altitudeRms<6;maximumDeniedError<18;rotorDetectionLatency<2;...
    finalSOC>configuration.battery.reserveSOC;covarianceFinite;...
    maximumWrenchResidual<18;safeOutcome;quaternionNormError<1e-8];

verification.Table=table(requirementId,requirement,limit,measured,pass,...
    'VariableNames',{'RequirementID','Requirement','Limit','Measured','Pass'});
verification.PassCount=sum(pass);
verification.TotalCount=numel(pass);
verification.OverallPass=all(pass);
verification.PositionEstimationError=positionError;
verification.MaximumDeniedError=maximumDeniedError;
verification.AltitudeRms=altitudeRms;
verification.RotorDetectionLatency=rotorDetectionLatency;
verification.FinalSOC=finalSOC;
verification.MeanSaturation=meanSaturation;
verification.MaximumWrenchResidual=maximumWrenchResidual;
verification.QuaternionNormError=quaternionNormError;
end
