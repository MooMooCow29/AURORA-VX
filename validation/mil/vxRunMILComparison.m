function report = vxRunMILComparison()
%VXRUNMILCOMPARISON Compare MATLAB reference outputs with Simulink MIL bridge.

projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','mil');
if ~isfolder(outputFolder), mkdir(outputFolder); end
modelPath=build_AURORA_VX_MIL_bridge();
[~,modelName]=fileparts(modelPath);

rng(24062026,'twister');
numberOfSamples=250;
time=(0:numberOfSamples-1)'*0.02;
inputs=zeros(numberOfSamples,25);
expected=zeros(numberOfSamples,18);
configuration=vxDefaultConfiguration("nominal");
hoverThrust=configuration.vehicle.mass*configuration.environment.gravity/4;
for index=1:numberOfSamples
    inputs(index,1:3)=[500*rand,200*(rand-0.5),10+60*rand];
    inputs(index,4:6)=10*randn(1,3);
    inputs(index,7:10)=vxEulerToQuaternion(deg2rad([12;12;180].*(2*rand(3,1)-1))).';
    inputs(index,11:13)=deg2rad(15)*randn(1,3);
    inputs(index,14:16)=inputs(index,1:3)+[80*randn,80*randn,20*randn];
    inputs(index,17)=randi([1 6]);
    inputs(index,18:21)=0.70+0.30*rand(1,4);
    inputs(index,22:25)=hoverThrust*(0.7+0.6*rand(1,4));
    expected(index,:)=vxMilCoreVector(inputs(index,:)').';
end

vxMilInput=timeseries(inputs,time); %#ok<NASGU>
assignin('base','vxMilInput',vxMilInput);
load_system(modelPath);
simulationInput=Simulink.SimulationInput(modelName);
simulationInput=simulationInput.setModelParameter('StopTime',num2str(time(end)));
simulationOutput=sim(simulationInput);
actualObject=simulationOutput.get('vxMilOutput');
actual=squeeze(actualObject.Data);
if isvector(actual) && numberOfSamples==1
    actual=reshape(actual,1,[]);
elseif size(actual,1)==18 && size(actual,2)==numberOfSamples
    actual=actual.';
end
if size(actual,1)~=numberOfSamples || size(actual,2)~=18
    close_system(modelName,0);
    error('AURORA:MILShapeMismatch', ...
        'Expected %d-by-18 MIL output, received %s.', ...
        numberOfSamples,mat2str(size(actual)));
end
close_system(modelName,0);

difference=actual-expected;
absoluteMaximum=max(abs(difference),[],'all');
relativeMaximum=max(abs(difference)./max(abs(expected),1e-12),[],'all');
absoluteTolerance=1e-10;
relativeTolerance=1e-10;

report=struct('Samples',numberOfSamples,'AbsoluteMaximum',absoluteMaximum, ...
    'RelativeMaximum',relativeMaximum,'AbsoluteTolerance',absoluteTolerance, ...
    'RelativeTolerance',relativeTolerance, ...
    'Passed',absoluteMaximum<=absoluteTolerance && relativeMaximum<=relativeTolerance, ...
    'ModelPath',modelPath,'GeneratedAt',datetime('now'), ...
    'IndependenceLevel','Shared-reference MIL execution bridge');
writematrix([time inputs expected actual difference], ...
    fullfile(outputFolder,'mil_comparison.csv'));
save(fullfile(outputFolder,'mil_comparison.mat'),'report','inputs','expected','actual','difference');
if ~report.Passed
    error('AURORA:MILComparisonFailed','MIL comparison exceeded tolerance.');
end
end
