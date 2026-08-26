function report = vxRunSILComparison()
%VXRUNSILCOMPARISON Compare normal-mode native avionics with generated C SIL.

projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','sil');
if ~isfolder(outputFolder), mkdir(outputFolder); end
if ~license('test','Simulink') || ~license('test','RTW_Embedded_Coder')
    error('AURORA:EmbeddedCoderRequired','Embedded Coder is required for SIL.');
end
native=build_AURORA_VX_native_avionics(projectRoot);
vxCodeGenerationGate();
[time,inputs,~]=vxGenerateAvionicsQualificationSet(500,21072026);
vxNativeInput=timeseries(inputs,time); %#ok<NASGU>
assignin('base','vxNativeInput',vxNativeInput);
load_system(native.HarnessPath);
block=[native.HarnessName '/Native Avionics'];
simIn=Simulink.SimulationInput(native.HarnessName);
simIn=simIn.setModelParameter('StopTime',num2str(time(end)));

set_param(block,'SimulationMode','Normal','CodeInterface','Model reference');
normalOut=sim(simIn);
normal=normaliseOutput(normalOut.get('vxNativeOutput'),[numel(time) 18]);

set_param(block,'SimulationMode','Software-in-the-loop (SIL)', ...
    'CodeInterface','Model reference');
silStart=tic;
silOut=sim(simIn);
silSeconds=toc(silStart);
sil=normaliseOutput(silOut.get('vxNativeOutput'),[numel(time) 18]);
set_param(block,'SimulationMode','Normal');
close_system(native.HarnessName,0);

difference=sil-normal;
absoluteMaximum=max(abs(difference),[],'all');
relativeMaximum=max(abs(difference)./max(abs(normal),1e-9),[],'all');
absoluteTolerance=1e-9;
relativeTolerance=1e-8;

report=struct;
report.Samples=numel(time);
report.AbsoluteMaximum=absoluteMaximum;
report.RelativeMaximum=relativeMaximum;
report.AbsoluteTolerance=absoluteTolerance;
report.RelativeTolerance=relativeTolerance;
report.SILWallSeconds=silSeconds;
report.SILSecondsPerSample=silSeconds/numel(time);
report.Passed=absoluteMaximum<=absoluteTolerance && ...
    relativeMaximum<=relativeTolerance;
report.GeneratedAt=datetime('now');
writematrix([time inputs normal sil difference], ...
    fullfile(outputFolder,'normal_sil_comparison.csv'));
save(fullfile(outputFolder,'sil_comparison.mat'), ...
    'report','inputs','normal','sil','difference');
if ~report.Passed
    error('AURORA:SILComparisonFailed','Normal versus SIL exceeded tolerance.');
end
end

function actual=normaliseOutput(outputObject,expectedSize)
actual=squeeze(outputObject.Data);
if size(actual,1)==expectedSize(2) && size(actual,2)==expectedSize(1)
    actual=actual.';
end
if ~isequal(size(actual),expectedSize)
    error('AURORA:SILShape','Expected %s, received %s.', ...
        mat2str(expectedSize),mat2str(size(actual)));
end
end
