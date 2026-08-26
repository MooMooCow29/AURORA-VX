function tests=test_vxHardwareReadiness
tests=functiontests(localfunctions);
end
function portableBoundaryIsComplete(testCase)
report=vxHardwareReadinessGate();
verifyTrue(testCase,report.Passed);
verifyFalse(testCase,report.PhysicalPILCompleted);
verifyFalse(testCase,report.ClosedLoopHILCompleted);
end
