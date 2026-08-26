function report = vxSyntaxGate()
%VXSYNTAXGATE Parse and analyse all release MATLAB files.
%
% codeIssues invokes MATLAB Code Analyzer, including parse-error reporting.
% Legacy v1 files are excluded from the v2 release gate but remain packaged.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','syntax');
if ~isfolder(outputFolder), mkdir(outputFolder); end

files = dir(fullfile(projectRoot,'**','*.m'));
paths = strings(0,1);
for index = 1:numel(files)
    path = fullfile(files(index).folder,files(index).name);
    if contains(path,[filesep 'legacy_v1' filesep]) || ...
            contains(path,[filesep 'reports' filesep])
        continue;
    end
    paths(end+1,1) = string(path); %#ok<AGROW>
end

issues = codeIssues(paths);
export(issues,fullfile(outputFolder,'code_issues.json'), ...
    FileFormat="json");
save(fullfile(outputFolder,'code_issues.mat'),'issues');

issueTable = issues.Issues;
if isempty(issueTable)
    errorIssues = issueTable;
else
    errorMask = string(issueTable.Severity)=="error";
    errorIssues = issueTable(errorMask,:);
end

report = struct;
report.FilesAnalysed = numel(paths);
report.TotalIssues = height(issueTable);
report.ParseErrors = height(errorIssues);
report.Passed = isempty(errorIssues);
report.OutputFolder = outputFolder;
report.GeneratedAt = datetime('now');

writetable(issueTable,fullfile(outputFolder,'code_issues.csv'));
save(fullfile(outputFolder,'syntax_gate.mat'),'report');

if ~report.Passed
    disp(errorIssues);
    error('AURORA:SyntaxGateFailed', ...
        'MATLAB Code Analyzer reported %d parse errors.',report.ParseErrors);
end
fprintf('Syntax gate passed: %d files, %d total analyser findings.\n', ...
    report.FilesAnalysed,report.TotalIssues);
end
