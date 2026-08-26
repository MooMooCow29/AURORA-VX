function tests=test_vxHilProtocol
tests=functiontests(localfunctions);
end
function protocolGatePasses(testCase)
report=vxHilProtocolGate();
verifyTrue(testCase,report.Passed);
verifyTrue(testCase,report.KnownCrcPassed);
verifyTrue(testCase,report.CrcRejected);
verifyTrue(testCase,report.RecoveryPassed);
end
