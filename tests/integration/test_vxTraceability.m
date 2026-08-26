function tests=test_vxTraceability
tests=functiontests(localfunctions);
end
function allImplementedRequirementsMapped(testCase)
report=vxTraceabilityAudit();
verifyTrue(testCase,report.Passed);
end
