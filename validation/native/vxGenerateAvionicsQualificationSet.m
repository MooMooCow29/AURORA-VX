function [time,inputs,expected] = vxGenerateAvionicsQualificationSet(numberOfSamples,seed)
%VXGENERATEAVIONICSQUALIFICATIONSET Deterministic avionics test vectors.

if nargin < 1, numberOfSamples=400; end
if nargin < 2, seed=21062026; end
rng(seed,'twister');
time=(0:numberOfSamples-1)'*0.02;
inputs=zeros(numberOfSamples,25);
expected=zeros(numberOfSamples,18);
configuration=vxDefaultConfiguration("nominal");
hoverThrust=configuration.vehicle.mass*configuration.environment.gravity/4;

for index=1:numberOfSamples
    inputs(index,1:3)=[500*rand,240*(rand-0.5),5+70*rand];
    inputs(index,4:6)=12*randn(1,3);
    inputs(index,7:10)=vxEulerToQuaternion( ...
        deg2rad([18;18;180].*(2*rand(3,1)-1))).';
    inputs(index,11:13)=deg2rad(20)*randn(1,3);
    inputs(index,14:16)=inputs(index,1:3)+[100*randn,100*randn,25*randn];
    inputs(index,17)=randi([1 6]);
    inputs(index,18:21)=0.62+0.53*rand(1,4);
    inputs(index,22:25)=hoverThrust*(0.45+1.10*rand(1,4));
end

% Directed rows challenge modes, clamp boundaries, quaternion handling,
% saturation, yaw selection and allocator regularisation. These rows improve
% structural coverage and make failures reproducible.
directedRows=min(24,numberOfSamples);
for row=1:directedRows
    inputs(row,:)=[0 0 35,0 0 0,1 0 0 0,0 0 0,300 -220 65,2, ...
        1 1 1 1,hoverThrust hoverThrust hoverThrust hoverThrust];
end
for modeCode=1:min(6,directedRows)
    inputs(modeCode,17)=modeCode;
    inputs(modeCode,18:21)=[1 1 0.65 1];
end
if directedRows>=7
    inputs(7,7:10)=[-1 0 0 0];                 % quaternion sign branch
end
if directedRows>=8
    inputs(8,7:10)=[0 0 0 0];                  % zero-norm recovery
end
if directedRows>=9
    inputs(9,14:16)=inputs(9,1:3);              % yaw from attitude
end
if directedRows>=10
    inputs(10,14:16)=[2 1 36];                  % no horizontal limiting
end
if directedRows>=11
    inputs(11,14:16)=[300 300 300];             % command saturation
end
if directedRows>=12
    inputs(12,14:16)=[-300 -300 -200];          % negative saturation
end
if directedRows>=13
    inputs(13,18:21)=[0.2 1 1 1];               % lower effectiveness clamp
end
if directedRows>=14
    inputs(14,18:21)=[1.4 1 1 1];               % upper effectiveness clamp
end
if directedRows>=15
    inputs(15,22:25)=[-5 -2 0 3];               % previous-command clamp
end
if directedRows>=16
    inputs(16,4:6)=[50 -50 20];                 % acceleration saturation
end
if directedRows>=17
    inputs(17,7:10)=vxEulerToQuaternion(deg2rad([25;25;45])).';
end
if directedRows>=18
    inputs(18,7:10)=vxEulerToQuaternion(deg2rad([-25;-25;-120])).';
end
if directedRows>=19
    inputs(19,1:3)=[0 0 0]; inputs(19,14:16)=[0 0 1000];
end
if directedRows>=20
    inputs(20,1:3)=[0 0 100]; inputs(20,14:16)=[0 0 -1000];
end
if directedRows>=21
    inputs(21,11:13)=deg2rad([180 -180 180]);
end
if directedRows>=22
    inputs(22,18:21)=[0.55 1.15 0.55 1.15];
end
if directedRows>=23
    inputs(23,22:25)=34*[1 1 1 1];
end
if directedRows>=24
    inputs(24,14:16)=[0.5 0.5 35];
    inputs(24,7:10)=vxEulerToQuaternion(deg2rad([0;0;170])).';
end

for index=1:numberOfSamples
    expected(index,:)=vxMilCoreVector(inputs(index,:)').';
end
end
