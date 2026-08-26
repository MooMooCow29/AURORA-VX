function tests=test_vxCombinedMission
tests=functiontests(localfunctions);
end
function combinedFaultResponse(testCase)
configuration=vxDefaultConfiguration("combined");
configuration.runtime.realTimeFactor=0;
result=vxSimulateMission(configuration);
verifyTrue(testCase,result.FinalHealth.rotorConfirmed);
verifyEqual(testCase,result.FinalHealth.rotorIndex,configuration.faults.rotor.index);
verifyTrue(testCase,result.FinalMission.diverted);
verifyLessThan(testCase,result.Verification.RotorDetectionLatency,3);
end
