function health = vxInitialiseHealth()
%VXINITIALISEHEALTH Initialise deterministic health monitors.
health.gnssAvailable=true;
health.navigationStatus="INITIALISING";
health.rotorEffectivenessEstimate=ones(4,1);
health.rotorPersistence=zeros(4,1);
health.rotorConfirmed=false;
health.rotorIndex=0;
health.rotorDetectionTime=NaN;
health.previousMotorCommand=zeros(4,1);
health.energyStatus="NOMINAL";
health.activeFaults=strings(0,1);
end
