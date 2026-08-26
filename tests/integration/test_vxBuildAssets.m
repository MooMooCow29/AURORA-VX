function tests=test_vxBuildAssets
tests=functiontests(localfunctions);
end
function dictionaryBuildsWhenAvailable(testCase)
if ~license('test','Simulink'), return; end
projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath'))));
dictionaryPath=build_AURORA_VX_dictionary(projectRoot);
verifyTrue(testCase,isfile(dictionaryPath));
end
