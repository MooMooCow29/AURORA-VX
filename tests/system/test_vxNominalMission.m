function tests=test_vxNominalMission
tests=functiontests(localfunctions);
end
function nominalNumerics(testCase)
configuration=vxDefaultConfiguration("nominal");
configuration.runtime.realTimeFactor=0;
result=vxSimulateMission(configuration);
verifyLessThan(testCase,result.Verification.QuaternionNormError,1e-8);
verifyGreaterThan(testCase,result.FinalEnergy.soc,configuration.battery.reserveSOC);
verifyTrue(testCase,all(result.Log.truePosition(:,3)>=-1e-9));
end
