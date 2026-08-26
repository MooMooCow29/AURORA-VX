function summary = run_vx_tests()
%RUN_VX_TESTS Run all AURORA-VX regression tests.
AURORA_VX_startup();
testRoot=fileparts(mfilename('fullpath'));
results=runtests(testRoot,'IncludeSubfolders',true);
summary=table(string({results.Name}).',[results.Passed].',[results.Failed].',...
    [results.Incomplete].',[results.Duration].',...
    'VariableNames',{'Test','Passed','Failed','Incomplete','Duration_s'});
disp(summary);
fprintf('\nPassed: %d / %d\n',sum(summary.Passed),height(summary));
if any(summary.Failed) || any(summary.Incomplete)
    error('AURORA:TestFailure','One or more AURORA-VX tests failed or were incomplete.');
end
end
