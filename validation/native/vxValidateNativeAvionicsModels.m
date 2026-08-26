function report = vxValidateNativeAvionicsModels()
%VXVALIDATENATIVEAVIONICSMODELS Build and compile independent avionics models.

projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','native_models');
if ~isfolder(outputFolder), mkdir(outputFolder); end
if ~license('test','Simulink')
    error('AURORA:SimulinkRequired','Simulink is mandatory for v2.1.');
end

buildReport=build_AURORA_VX_native_avionics(projectRoot);
load_system(buildReport.ModelPath);
set_param(buildReport.ModelName,'SimulationCommand','update');
inputWidth=str2double(get_param([buildReport.ModelName '/AvionicsInput'],'PortDimensions'));
outputWidth=str2double(get_param([buildReport.ModelName '/AvionicsOutput'],'PortDimensions'));
close_system(buildReport.ModelName,0);

source=fileread(fullfile(projectRoot,'models','native', ...
    'build_AURORA_VX_native_avionics.m'));
forbidden={"vxGuidance(","vxFlightController(","vxControlAllocator(", ...
    "vxMilCoreVector("};
forbiddenFound=false(size(forbidden));
for index=1:numel(forbidden)
    forbiddenFound(index)=contains(source,forbidden{index});
end

report=struct;
report.ModelPath=buildReport.ModelPath;
report.HarnessPath=buildReport.HarnessPath;
report.InputWidth=inputWidth;
report.OutputWidth=outputWidth;
report.ForbiddenReferenceCalls=string(forbidden(forbiddenFound));
report.IndependentImplementation=~any(forbiddenFound);
report.Passed=report.InputWidth==25 && report.OutputWidth==18 && ...
    report.IndependentImplementation;
report.GeneratedAt=datetime('now');
save(fullfile(outputFolder,'native_models_validation.mat'),'report');
if ~report.Passed
    error('AURORA:NativeModelValidationFailed', ...
        'Independent native avionics validation failed.');
end
end
