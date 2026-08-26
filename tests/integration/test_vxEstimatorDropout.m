function tests=test_vxEstimatorDropout
tests=functiontests(localfunctions);
end
function estimatorRemainsFinite(testCase)
configuration=vxDefaultConfiguration("gnss");
configuration.runtime.duration=42;
configuration.runtime.realTimeFactor=0;
result=vxSimulateMission(configuration);
verifyTrue(testCase,all(isfinite(result.Log.estimatedPosition),'all'));
verifyTrue(testCase,all(isfinite(result.Log.covarianceTrace)));
verifyGreaterThan(testCase,max(result.Log.uncertainty),min(result.Log.uncertainty));
end
