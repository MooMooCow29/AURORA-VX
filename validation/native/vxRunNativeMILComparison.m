function report = vxRunNativeMILComparison()
%VXRUNNATIVEMILCOMPARISON Reference versus independent native Simulink MIL.

projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','native_mil');
if ~isfolder(outputFolder), mkdir(outputFolder); end
buildReport=build_AURORA_VX_native_avionics(projectRoot);
[time,inputs,expected]=vxGenerateAvionicsQualificationSet(400,21062026);

vxNativeInput=timeseries(inputs,time); %#ok<NASGU>
assignin('base','vxNativeInput',vxNativeInput);
load_system(buildReport.HarnessPath);
modelBlock=[buildReport.HarnessName '/Native Avionics'];
set_param(modelBlock,'SimulationMode','Normal');
simIn=Simulink.SimulationInput(buildReport.HarnessName);
simIn=simIn.setModelParameter('StopTime',num2str(time(end)));
simOut=sim(simIn);
actual=normaliseOutput(simOut.get('vxNativeOutput'),size(expected));
close_system(buildReport.HarnessName,0);

difference=actual-expected;
absoluteMaximum=max(abs(difference),[],'all');
relativeMaximum=max(abs(difference)./max(abs(expected),1e-9),[],'all');
channelAbsoluteMaximum=max(abs(difference),[],1);
absoluteTolerance=2e-7;
relativeTolerance=2e-7;

report=struct;
report.Samples=size(inputs,1);
report.AbsoluteMaximum=absoluteMaximum;
report.RelativeMaximum=relativeMaximum;
report.ChannelAbsoluteMaximum=channelAbsoluteMaximum;
report.AbsoluteTolerance=absoluteTolerance;
report.RelativeTolerance=relativeTolerance;
report.IndependenceLevel='Independent code-generation-compatible MATLAB Function blocks';
report.Passed=absoluteMaximum<=absoluteTolerance && ...
    relativeMaximum<=relativeTolerance;
report.GeneratedAt=datetime('now');
writematrix([time inputs expected actual difference], ...
    fullfile(outputFolder,'native_mil_comparison.csv'));
save(fullfile(outputFolder,'native_mil_comparison.mat'), ...
    'report','inputs','expected','actual','difference');
if ~report.Passed
    error('AURORA:NativeMILFailed','Independent native MIL exceeded tolerance.');
end
end

function actual=normaliseOutput(outputObject,expectedSize)
actual=squeeze(outputObject.Data);
if size(actual,1)==expectedSize(2) && size(actual,2)==expectedSize(1)
    actual=actual.';
end
if ~isequal(size(actual),expectedSize)
    error('AURORA:NativeMILShape','Expected %s, received %s.', ...
        mat2str(expectedSize),mat2str(size(actual)));
end
end
