function tests=test_vxMILBridge
tests=functiontests(localfunctions);
end
function milBridgeMatches(testCase)
if ~license('test','Simulink'), return; end
report=vxRunMILComparison();
verifyTrue(testCase,report.Passed);
end
