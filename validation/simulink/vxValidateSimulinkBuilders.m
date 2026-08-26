function report = vxValidateSimulinkBuilders()
%VXVALIDATESIMULINKBUILDERS Generate, load and compile every Simulink asset.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','simulink');
if ~isfolder(outputFolder), mkdir(outputFolder); end

if ~license('test','Simulink')
    error('AURORA:SimulinkRequired','Simulink is required for this release gate.');
end

assets = build_AURORA_VX_assets();
modelsFolder = fullfile(projectRoot,'models','generated');
modelFiles = dir(fullfile(modelsFolder,'*.slx'));
modelFiles = modelFiles(~strcmp({modelFiles.name},'AURORA_VX_MIL_Bridge.slx'));
modelNames=strings(numel(modelFiles),1);
modelPaths=strings(numel(modelFiles),1);
compilePassed=false(numel(modelFiles),1);
errorMessages=strings(numel(modelFiles),1);
for index = 1:numel(modelFiles)
    modelPath = fullfile(modelFiles(index).folder,modelFiles(index).name);
    [~,modelName] = fileparts(modelPath);
    modelNames(index)=string(modelName);
    modelPaths(index)=string(modelPath);
    load_system(modelPath);
    try
        set_param(modelName,'SimulationCommand','update');
        compilePassed(index) = true;
    catch exception
        compilePassed(index) = false;
        errorMessages(index) = string(exception.message);
    end
    close_system(modelName,0);
end
results=table(modelNames,modelPaths,compilePassed,errorMessages, ...
    'VariableNames',{'Model','Path','CompilePassed','Error'});
writetable(results,fullfile(outputFolder,'model_compile_results.csv'));
report = struct('Assets',assets,'Models',results, ...
    'Passed',all(results.CompilePassed),'GeneratedAt',datetime('now'));
save(fullfile(outputFolder,'simulink_builder_validation.mat'),'report');
if ~report.Passed
    error('AURORA:SimulinkBuilderFailed','One or more generated models failed update/compile.');
end
end
