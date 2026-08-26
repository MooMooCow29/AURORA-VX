function report = vxValidateStateflowSupervisor()
%VXVALIDATESTATEFLOWSUPERVISOR Execute the supervisor qualification set.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','stateflow');
if ~isfolder(outputFolder), mkdir(outputFolder); end
buildReport = build_AURORA_VX_stateflow_supervisor(projectRoot);
modelsFolder = fileparts(buildReport.ModelPath);
addpath(modelsFolder,'-begin');

harnessName = 'AURORA_VX_StateflowHarness';
harnessPath = fullfile(modelsFolder,[harnessName '.slx']);
buildHarness(harnessName,harnessPath,buildReport.ModelName);

testCases = vxGenerateStateflowQualificationSet();
visitedAll = uint8([]);
casePassed = false(numel(testCases),1);
caseName = strings(numel(testCases),1);
caseVisited = strings(numel(testCases),1);
records = table();

load_system(harnessPath);
for caseIndex = 1:numel(testCases)
    testCase = testCases(caseIndex);
    caseName(caseIndex) = testCase.Name;
    vxStateflowInput = timeseries(double(testCase.Data),testCase.Time); %#ok<NASGU>
    assignin('base','vxStateflowInput',vxStateflowInput);

    simIn = Simulink.SimulationInput(harnessName);
    simIn = simIn.setModelParameter('StopTime',num2str(testCase.Time(end)));
    simOut = sim(simIn);
    actual = normaliseOutput(simOut.get('vxStateflowOutput'), ...
        [numel(testCase.Time) 3]);
    visited = unique(uint8(actual(:,1))).';
    visitedAll = union(visitedAll,visited);
    caseVisited(caseIndex) = string(mat2str(visited));
    casePassed(caseIndex) = isempty(setdiff(testCase.RequiredModes,visited));

    caseColumn = repmat(testCase.Name,numel(testCase.Time),1);
    caseTable = table(caseColumn,testCase.Time, ...
        testCase.Data(:,1),testCase.Data(:,2),testCase.Data(:,3), ...
        testCase.Data(:,4),testCase.Data(:,5),testCase.Data(:,6), ...
        testCase.Data(:,7),actual(:,1),actual(:,2),actual(:,3), ...
        'VariableNames',{'TestCase','Time_s','MissionReady','NavDenied', ...
        'RotorFault','EnergyLow','SafeLand','FinalLeg','Landed', ...
        'ModeCode','DivertRequest','LandRequest'});
    records = [records;caseTable]; %#ok<AGROW>
end
close_system(harnessName,0);

requiredAll = uint8(0:7);
missing = setdiff(requiredAll,visitedAll);
caseSummary = table(caseName,caseVisited,casePassed, ...
    'VariableNames',{'TestCase','VisitedModes','Passed'});

report = struct;
report.ModelPath = buildReport.ModelPath;
report.HarnessPath = harnessPath;
report.States = buildReport.States;
report.TransitionCount = buildReport.TransitionCount;
report.ScenarioCount = numel(testCases);
report.VisitedModes = visitedAll;
report.RequiredModes = requiredAll;
report.MissingModes = missing;
report.CaseSummary = caseSummary;
report.Passed = isempty(missing) && all(casePassed) && ...
    buildReport.TransitionCount >= 19;
report.GeneratedAt = datetime('now');

writetable(records,fullfile(outputFolder, ...
    'stateflow_supervisor_scenarios.csv'));
writetable(caseSummary,fullfile(outputFolder, ...
    'stateflow_case_summary.csv'));
save(fullfile(outputFolder,'stateflow_validation.mat'), ...
    'report','testCases','records');
if ~report.Passed
    error('AURORA:StateflowValidationFailed', ...
        'Stateflow supervisor qualification did not exercise all modes.');
end
end

function buildHarness(harnessName,harnessPath,supervisorName)
if bdIsLoaded(harnessName), close_system(harnessName,0); end
if isfile(harnessPath), delete(harnessPath); end
new_system(harnessName,'Model');
set_param(harnessName,'SolverType','Fixed-step','Solver','FixedStepDiscrete', ...
    'FixedStep','0.1','StopTime','6','ReturnWorkspaceOutputs','on');
add_block('simulink/Sources/From Workspace',[harnessName '/Scenario'], ...
    'VariableName','vxStateflowInput','Position',[45 110 160 140]);
add_block('simulink/Signal Routing/Demux',[harnessName '/Inputs'], ...
    'Outputs','7','Position',[210 55 215 295]);
add_block('simulink/Ports & Subsystems/Model',[harnessName '/Supervisor'], ...
    'ModelName',supervisorName,'Position',[320 55 545 295]);
add_block('simulink/Signal Routing/Mux',[harnessName '/Outputs'], ...
    'Inputs','3','Position',[620 95 625 255]);
add_block('simulink/Sinks/To Workspace',[harnessName '/Supervisor Output'], ...
    'VariableName','vxStateflowOutput','SaveFormat','Timeseries', ...
    'Position',[710 145 845 175]);
add_line(harnessName,'Scenario/1','Inputs/1','autorouting','on');
for index = 1:7
    add_line(harnessName,['Inputs/' num2str(index)], ...
        ['Supervisor/' num2str(index)],'autorouting','on');
end
for index = 1:3
    add_line(harnessName,['Supervisor/' num2str(index)], ...
        ['Outputs/' num2str(index)],'autorouting','on');
end
add_line(harnessName,'Outputs/1','Supervisor Output/1','autorouting','on');
save_system(harnessName,harnessPath);
set_param(harnessName,'SimulationCommand','update');
end

function actual = normaliseOutput(outputObject,expectedSize)
actual = squeeze(outputObject.Data);
if size(actual,1) == expectedSize(2) && size(actual,2) == expectedSize(1)
    actual = actual.';
end
if ~isequal(size(actual),expectedSize)
    error('AURORA:StateflowOutputShape','Expected %s, received %s.', ...
        mat2str(expectedSize),mat2str(size(actual)));
end
end
