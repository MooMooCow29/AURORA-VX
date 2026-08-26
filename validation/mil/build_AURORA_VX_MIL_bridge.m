function modelPath = build_AURORA_VX_MIL_bridge()
%BUILD_AURORA_VX_MIL_BRIDGE Build executable Simulink MIL bridge model.
%
% This bridge proves deterministic Simulink execution and data exchange. It
% intentionally calls the reference core through an Interpreted MATLAB Fcn.
% The next release must replace it with native Simulink component models
% before SIL/code-generation equivalence is claimed.

projectRoot=AURORA_VX_startup();
if ~license('test','Simulink')
    error('AURORA:SimulinkRequired','Simulink is required for MIL validation.');
end
modelName='AURORA_VX_MIL_Bridge';
modelFolder=fullfile(projectRoot,'models','generated');
if ~isfolder(modelFolder), mkdir(modelFolder); end
modelPath=fullfile(modelFolder,[modelName '.slx']);
if bdIsLoaded(modelName), close_system(modelName,0); end
if isfile(modelPath), delete(modelPath); end

new_system(modelName,'Model');
set_param(modelName,'SolverType','Fixed-step','Solver','FixedStepDiscrete', ...
    'FixedStep','0.02','StopTime','4.98','ReturnWorkspaceOutputs','on');
add_block('simulink/Sources/From Workspace',[modelName '/Qualification Inputs'], ...
    'VariableName','vxMilInput','Position',[60 95 190 125]);
add_block('simulink/User-Defined Functions/Interpreted MATLAB Fcn', ...
    [modelName '/AURORA Reference Core'], ...
    'MATLABFcn','vxMilCoreVector(u)','OutputDimensions','18', ...
    'Position',[280 75 510 145]);
add_block('simulink/Sinks/To Workspace',[modelName '/MIL Output'], ...
    'VariableName','vxMilOutput','SaveFormat','Timeseries', ...
    'Position',[620 95 750 125]);
add_line(modelName,'Qualification Inputs/1','AURORA Reference Core/1','autorouting','on');
add_line(modelName,'AURORA Reference Core/1','MIL Output/1','autorouting','on');
Simulink.Annotation(modelName,[ ...
    "AURORA-VX MODEL-IN-THE-LOOP EXECUTION BRIDGE" newline ...
    "Purpose: deterministic Simulink execution and interface comparison" newline ...
    "Restriction: shared reference algorithm; not independent implementation equivalence" newline ...
    "PUBLIC / SYNTHETIC / NON-FLIGHT"], ...
    'Position',[60 220 750 325],'FontSize',12,'FontWeight','bold');
save_system(modelName,modelPath);
close_system(modelName,0);
end
