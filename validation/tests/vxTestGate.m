function report = vxTestGate()
%VXTESTGATE Run MATLAB tests and create JUnit-compatible evidence.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','tests');
if ~isfolder(outputFolder), mkdir(outputFolder); end

import matlab.unittest.TestRunner
import matlab.unittest.TestSuite
import matlab.unittest.plugins.XMLPlugin

suite = TestSuite.fromFolder(fullfile(projectRoot,'tests'), ...
    'IncludingSubfolders',true);
runner = TestRunner.withTextOutput( ...
    'OutputDetail',matlab.unittest.Verbosity.Concise);
runner.addPlugin(XMLPlugin.producingJUnitFormat( ...
    fullfile(outputFolder,'junit-results.xml')));
results = runner.run(suite);
summary = table(string({results.Name}).',[results.Passed].', ...
    [results.Failed].',[results.Incomplete].',[results.Duration].', ...
    'VariableNames',{'Test','Passed','Failed','Incomplete','Duration_s'});
writetable(summary,fullfile(outputFolder,'test_summary.csv'));
save(fullfile(outputFolder,'test_results.mat'),'results','summary');

report = struct('Total',numel(results),'Passed',sum([results.Passed]), ...
    'Failed',sum([results.Failed]),'Incomplete',sum([results.Incomplete]), ...
    'OutputFolder',outputFolder,'GeneratedAt',datetime('now'));
report.GatePassed = report.Failed==0 && report.Incomplete==0;
save(fullfile(outputFolder,'test_gate.mat'),'report');

if ~report.GatePassed
    error('AURORA:TestGateFailed', ...
        '%d tests failed and %d were incomplete.', ...
        report.Failed,report.Incomplete);
end
end
