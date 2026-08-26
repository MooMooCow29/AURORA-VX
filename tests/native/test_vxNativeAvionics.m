function tests=test_vxNativeAvionics
tests=functiontests(localfunctions);
end
function nativeModelsCompile(testCase)
if ~license('test','Simulink'), return; end
report=vxValidateNativeAvionicsModels();
verifyTrue(testCase,report.Passed);
end
function independentMILMatches(testCase)
if ~license('test','Simulink'), return; end
report=vxRunNativeMILComparison();
verifyTrue(testCase,report.Passed);
end
