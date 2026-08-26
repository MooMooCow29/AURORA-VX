function tests=test_vxESKFQualification
tests=functiontests(localfunctions);
end
function shortCampaignPasses(testCase)
report=vxRunESKFMonteCarlo(12);
verifyTrue(testCase,report.Passed);
verifyLessThanOrEqual(testCase,report.DivergenceRate,0.01);
end
