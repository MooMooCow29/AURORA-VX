function tests=test_vxStateflowSupervisor
tests=functiontests(localfunctions);
end
function supervisorVisitsRequiredModes(testCase)
if ~license('test','Stateflow'), return; end
report=vxValidateStateflowSupervisor();
verifyTrue(testCase,report.Passed);
verifyEmpty(testCase,report.MissingModes);
end
