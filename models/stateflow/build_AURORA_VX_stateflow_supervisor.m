function report = build_AURORA_VX_stateflow_supervisor(projectRoot)
%BUILD_AURORA_VX_STATEFLOW_SUPERVISOR Build mission supervisor Stateflow model.

if nargin < 1, projectRoot=AURORA_VX_startup(); end
if ~license('test','Simulink') || ~license('test','Stateflow')
    error('AURORA:StateflowRequired','Simulink and Stateflow are required.');
end
modelsFolder=fullfile(projectRoot,'models','generated');
if ~isfolder(modelsFolder), mkdir(modelsFolder); end
addpath(modelsFolder,'-begin');
modelName='AURORA_VX_MissionSupervisor_Stateflow';
modelPath=fullfile(modelsFolder,[modelName '.slx']);
if bdIsLoaded(modelName), close_system(modelName,0); end
if isfile(modelPath), delete(modelPath); end
new_system(modelName,'Model');
set_param(modelName,'SolverType','Fixed-step','Solver','FixedStepDiscrete', ...
    'FixedStep','0.1','StopTime','30','ReturnWorkspaceOutputs','on');
add_block('sflib/Chart',[modelName '/Mission Supervisor'], ...
    'Position',[270 65 530 335]);
chart=find(sfroot,'-isa','Stateflow.Chart','Path',[modelName '/Mission Supervisor']);
chart.ActionLanguage='C';
chart.ChartUpdate='DISCRETE';
chart.SampleTime='0.1';
chart.ExecuteAtInitialization=true;
chart.SupportVariableSizing=false;

inputs={'missionReady','navDenied','rotorFault','energyLow','safeLand','finalLeg','landed'};
for index=1:numel(inputs)
    d=Stateflow.Data(chart); d.Name=inputs{index}; d.Scope='Input';
    d.Props.Type.Method='Built-in'; d.DataType='boolean';
end
outputs={'modeCode','divertRequest','landRequest'};
for index=1:numel(outputs)
    d=Stateflow.Data(chart); d.Name=outputs{index}; d.Scope='Output';
    d.Props.Type.Method='Built-in';
    if index==1, d.DataType='uint8'; else, d.DataType='boolean'; end
end

states=struct;
states.PRE_FLIGHT=makeState(chart,[35 35 135 70], ...
    "PRE_FLIGHT"+newline+"entry: modeCode=0; divertRequest=false; landRequest=false;");
states.TAKEOFF=makeState(chart,[245 35 135 70], ...
    "TAKEOFF"+newline+"entry: modeCode=1; divertRequest=false; landRequest=false;");
states.MISSION=makeState(chart,[455 35 135 70], ...
    "MISSION"+newline+"entry: modeCode=2; divertRequest=false; landRequest=false;");
states.DEGRADED_NAV=makeState(chart,[455 165 150 75], ...
    "DEGRADED_NAV"+newline+"entry: modeCode=3; divertRequest=false; landRequest=false;");
states.DIVERT=makeState(chart,[245 165 135 75], ...
    "DIVERT"+newline+"entry: modeCode=4; divertRequest=true; landRequest=false;");
states.LANDING=makeState(chart,[455 300 135 75], ...
    "LANDING"+newline+"entry: modeCode=5; divertRequest=false; landRequest=true;");
states.CONTROLLED=makeState(chart,[225 300 175 75], ...
    "CONTROLLED_LANDING"+newline+"entry: modeCode=6; divertRequest=true; landRequest=true;");
states.COMPLETE=makeState(chart,[35 300 135 75], ...
    "COMPLETE"+newline+"entry: modeCode=7; divertRequest=false; landRequest=false;");

defaultTransition=Stateflow.Transition(chart);
defaultTransition.Destination=states.PRE_FLIGHT;
defaultTransition.DestinationOClock=0;
defaultTransition.SourceEndPoint=defaultTransition.DestinationEndPoint-[0 35];
defaultTransition.MidPoint=defaultTransition.DestinationEndPoint-[0 18];

connect(chart,states.PRE_FLIGHT,states.TAKEOFF,'[missionReady]');
connect(chart,states.TAKEOFF,states.CONTROLLED,'[safeLand]');
connect(chart,states.TAKEOFF,states.DIVERT,'[rotorFault || energyLow]');
connect(chart,states.TAKEOFF,states.DEGRADED_NAV,'[navDenied]');
connect(chart,states.TAKEOFF,states.LANDING,'[finalLeg]');
connect(chart,states.TAKEOFF,states.MISSION,'[!navDenied && !rotorFault && !energyLow]');
connect(chart,states.MISSION,states.CONTROLLED,'[safeLand]');
connect(chart,states.MISSION,states.DIVERT,'[rotorFault || energyLow]');
connect(chart,states.MISSION,states.DEGRADED_NAV,'[navDenied]');
connect(chart,states.MISSION,states.LANDING,'[finalLeg]');
connect(chart,states.DEGRADED_NAV,states.CONTROLLED,'[safeLand]');
connect(chart,states.DEGRADED_NAV,states.DIVERT,'[rotorFault || energyLow]');
connect(chart,states.DEGRADED_NAV,states.LANDING,'[finalLeg]');
connect(chart,states.DEGRADED_NAV,states.MISSION,'[!navDenied]');
connect(chart,states.DIVERT,states.CONTROLLED,'[safeLand]');
connect(chart,states.DIVERT,states.LANDING,'[finalLeg]');
connect(chart,states.LANDING,states.COMPLETE,'[landed]');
connect(chart,states.CONTROLLED,states.COMPLETE,'[landed]');

% Add ports around chart in stable chart-data order.
for index=1:numel(inputs)
    y=45+(index-1)*42;
    add_block('simulink/Ports & Subsystems/In1',[modelName '/' inputs{index}], ...
        'Position',[55 y 85 y+18],'Port',num2str(index));
    add_line(modelName,[inputs{index} '/1'],['Mission Supervisor/' num2str(index)], ...
        'autorouting','on');
end
for index=1:numel(outputs)
    y=110+(index-1)*70;
    add_block('simulink/Ports & Subsystems/Out1',[modelName '/' outputs{index}], ...
        'Position',[715 y 745 y+18],'Port',num2str(index));
    add_line(modelName,['Mission Supervisor/' num2str(index)], ...
        [outputs{index} '/1'],'autorouting','on');
end

Simulink.Annotation(modelName,[ ...
    "AURORA-VX v2.1 MISSION SUPERVISOR" newline ...
    "Stateflow owns discrete mission mode transitions; continuous control remains in native avionics components." newline ...
    "Every transition is challenged by the supervisor qualification harness." newline ...
    "PUBLIC / SYNTHETIC / NON-FLIGHT / NOT CERTIFIED"], ...
    'Position',[55 420 745 520],'FontSize',12,'FontWeight','bold');

save_system(modelName,modelPath);
set_param(modelName,'SimulationCommand','update');
report=struct('ModelName',modelName,'ModelPath',modelPath, ...
    'States',string(fieldnames(states)),'TransitionCount',numel(find(chart,'-isa','Stateflow.Transition')), ...
    'Passed',true,'GeneratedAt',datetime('now'));
save(fullfile(modelsFolder,'stateflow_supervisor_build.mat'),'report');
close_system(modelName,0);
end

function state=makeState(chart,position,label)
state=Stateflow.State(chart);
state.Position=position;
state.LabelString=label;
end

function transition=connect(chart,source,destination,label)
transition=Stateflow.Transition(chart);
transition.Source=source;
transition.Destination=destination;
transition.LabelString=label;
end
