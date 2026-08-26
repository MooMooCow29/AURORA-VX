function report = vxRunCoverageGate()
%VXRUNCOVERAGEGATE Collect model and Stateflow structural coverage.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','coverage');
if ~isfolder(outputFolder), mkdir(outputFolder); end
if ~license('test','Simulink_Coverage')
    error('AURORA:CoverageRequired', ...
        'Simulink Coverage is mandatory for v2.1.');
end

native = build_AURORA_VX_native_avionics(projectRoot);
stateflowReport = vxValidateStateflowSupervisor();

% Native avionics qualification set.
[time,inputs,~] = vxGenerateAvionicsQualificationSet(600,21082026);
vxNativeInput = timeseries(inputs,time); %#ok<NASGU>
assignin('base','vxNativeInput',vxNativeInput);
load_system(native.HarnessPath);
simIn = coverageInput(native.HarnessName,time(end));
simOut = sim(simIn);
nativeCoverage = simOut.covData;
[nativeDecision,nativeCondition,nativeMCDC] = coverageTriplet( ...
    nativeCoverage,native.ModelName);
cvhtml(fullfile(outputFolder,'native_avionics_coverage.html'), ...
    nativeCoverage,'-sRT=0');
close_system(native.HarnessName,0);

% Stateflow qualification is a set of fresh scenarios. Coverage is combined
% across simulations so each state and condition can be challenged without
% carrying state from one test case into another.
testCases = vxGenerateStateflowQualificationSet();
load_system(stateflowReport.HarnessPath);
stateflowCoverage = [];
for caseIndex = 1:numel(testCases)
    testCase = testCases(caseIndex);
    vxStateflowInput = timeseries(double(testCase.Data),testCase.Time); %#ok<NASGU>
    assignin('base','vxStateflowInput',vxStateflowInput);
    simIn = coverageInput('AURORA_VX_StateflowHarness',testCase.Time(end));
    simOut = sim(simIn);
    if isempty(stateflowCoverage)
        stateflowCoverage = simOut.covData;
    else
        stateflowCoverage = stateflowCoverage + simOut.covData;
    end
end
[stateDecision,stateCondition,stateMCDC] = coverageTriplet( ...
    stateflowCoverage,'AURORA_VX_MissionSupervisor_Stateflow');
cvhtml(fullfile(outputFolder,'stateflow_coverage.html'), ...
    stateflowCoverage,'-sRT=0');
close_system('AURORA_VX_StateflowHarness',0);

nativeDecisionPercent = ratio(nativeDecision);
nativeConditionPercent = ratio(nativeCondition);
nativeMCDCPercent = ratio(nativeMCDC);
stateDecisionPercent = ratio(stateDecision);
stateConditionPercent = ratio(stateCondition);
stateMCDCPercent = ratio(stateMCDC);

report = struct;
report.NativeDecision = nativeDecision;
report.NativeCondition = nativeCondition;
report.NativeMCDC = nativeMCDC;
report.StateflowDecision = stateDecision;
report.StateflowCondition = stateCondition;
report.StateflowMCDC = stateMCDC;
report.NativeDecisionPercent = nativeDecisionPercent;
report.NativeConditionPercent = nativeConditionPercent;
report.NativeMCDCPercent = nativeMCDCPercent;
report.StateflowDecisionPercent = stateDecisionPercent;
report.StateflowConditionPercent = stateConditionPercent;
report.StateflowMCDCPercent = stateMCDCPercent;
report.NativeReport = fullfile(outputFolder,'native_avionics_coverage.html');
report.StateflowReport = fullfile(outputFolder,'stateflow_coverage.html');
report.StateflowScenarioCount = numel(testCases);
report.Passed = nativeDecisionPercent >= 0.90 && ...
    nativeConditionPercent >= 0.85 && nativeMCDCPercent >= 0.70 && ...
    stateDecisionPercent >= 0.95 && stateConditionPercent >= 0.90 && ...
    stateMCDCPercent >= 0.80;
report.GeneratedAt = datetime('now');
save(fullfile(outputFolder,'coverage_gate.mat'),'report');
if ~report.Passed
    error('AURORA:CoverageGateFailed', ...
        'Coverage thresholds were not achieved. Review the HTML reports.');
end
end

function simIn = coverageInput(modelName,stopTime)
simIn = Simulink.SimulationInput(modelName);
simIn = simIn.setModelParameter('StopTime',num2str(stopTime));
simIn = simIn.setModelParameter('CovEnable','on');
simIn = simIn.setModelParameter('CovScope','EntireSystem');
simIn = simIn.setModelParameter('CovModelRefEnable','on');
simIn = simIn.setModelParameter('CovMetricStructuralLevel','MCDC');
simIn = simIn.setModelParameter('CovSaveSingleToWorkspaceVar','on');
simIn = simIn.setModelParameter('CovSaveName','covData');
end

function [decision,condition,mcdc] = coverageTriplet(data,modelName)
% Coverage returned from a harness containing Model blocks may be cvdata or
% cvdatagroup depending on release and configuration. Try the direct query,
% then resolve the referenced model explicitly.
try
    decision = decisioninfo(data,modelName);
    condition = conditioninfo(data,modelName);
    mcdc = mcdcinfo(data,modelName);
catch
    modelData = get(data,modelName);
    decision = decisioninfo(modelData,modelName);
    condition = conditioninfo(modelData,modelName);
    mcdc = mcdcinfo(modelData,modelName);
end
if isempty(decision), decision = [0 0]; end
if isempty(condition), condition = [0 0]; end
if isempty(mcdc), mcdc = [0 0]; end
end

function output = ratio(values)
if numel(values) < 2 || values(2) == 0
    output = 1;
else
    output = values(1)/values(2);
end
end
