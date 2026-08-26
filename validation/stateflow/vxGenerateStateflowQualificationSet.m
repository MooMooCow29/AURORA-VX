function testCases = vxGenerateStateflowQualificationSet()
%VXGENERATESTATEFLOWQUALIFICATIONSET Deterministic supervisor scenarios.
%
% Input columns:
%   missionReady, navDenied, rotorFault, energyLow,
%   safeLand, finalLeg, landed
%
% Each scenario starts from a fresh chart instance. The set is designed to
% exercise every principal mode and both outcomes of compound transitions.

sampleTime = 0.1;
time = (0:sampleTime:6)';
numberOfSamples = numel(time);
emptyScenario = false(numberOfSamples,7);

testCases = repmat(struct('Name',"",'Time',time,'Data',emptyScenario, ...
    'RequiredModes',uint8([])),5,1);

% Normal mission: PRE_FLIGHT -> TAKEOFF -> MISSION -> LANDING -> COMPLETE.
data = emptyScenario;
data(:,1) = time >= 0.5;
data(:,6) = time >= 3.5;
data(:,7) = time >= 5.0;
testCases(1) = makeCase("Nominal",time,data,uint8([0 1 2 5 7]));

% GNSS denial and recovery: MISSION -> DEGRADED_NAV -> MISSION.
data = emptyScenario;
data(:,1) = time >= 0.5;
data(:,2) = time >= 1.5 & time < 2.8;
data(:,6) = time >= 4.2;
data(:,7) = time >= 5.2;
testCases(2) = makeCase("NavigationRecovery",time,data, ...
    uint8([0 1 2 3 5 7]));

% Confirmed rotor degradation requests diversion.
data = emptyScenario;
data(:,1) = time >= 0.5;
data(:,3) = time >= 1.7;
data(:,6) = time >= 4.0;
data(:,7) = time >= 5.2;
testCases(3) = makeCase("RotorDiversion",time,data, ...
    uint8([0 1 2 4 5 7]));

% Low energy challenges the second side of the OR diversion condition.
data = emptyScenario;
data(:,1) = time >= 0.5;
data(:,4) = time >= 1.8;
data(:,6) = time >= 4.0;
data(:,7) = time >= 5.2;
testCases(4) = makeCase("EnergyDiversion",time,data, ...
    uint8([0 1 2 4 5 7]));

% Operator command exercises CONTROLLED_LANDING independently of faults.
data = emptyScenario;
data(:,1) = time >= 0.5;
data(:,5) = time >= 2.0;
data(:,7) = time >= 4.4;
testCases(5) = makeCase("ControlledLanding",time,data, ...
    uint8([0 1 2 6 7]));
end

function output = makeCase(name,time,data,requiredModes)
output = struct('Name',string(name),'Time',time,'Data',data, ...
    'RequiredModes',requiredModes);
end
