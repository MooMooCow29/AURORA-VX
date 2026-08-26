function tests=test_vxShadowIsolation
tests=functiontests(localfunctions);
end
function shadowEstimatorCannotEnterControl(testCase)
projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath'))));
source=fileread(fullfile(projectRoot,'src','simulation','vxSimulateMission.m'));
verifyNotEmpty(testCase,regexp(source,'shadowEstimator=vxInitialiseEstimator','once'));
verifyEmpty(testCase,regexp(source,'vxGuidance\(shadowEstimator','once'));
verifyEmpty(testCase,regexp(source,'vxFlightController\(shadowEstimator','once'));
verifyNotEmpty(testCase,regexp(source,'vxGuidance\(estimator,mission','once'));
end
