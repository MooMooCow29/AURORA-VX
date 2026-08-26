function report = vxCodeGenerationGate()
%VXCODEGENERATIONGATE Generate production-style C for v2.1 components.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','codegen');
codeFolder = fullfile(outputFolder,'generated_code');
cacheFolder = fullfile(outputFolder,'cache');
if ~isfolder(outputFolder), mkdir(outputFolder); end
resetFolder(codeFolder);
resetFolder(cacheFolder);
if ~license('test','Simulink') || ~license('test','RTW_Embedded_Coder')
    error('AURORA:EmbeddedCoderRequired', ...
        'Embedded Coder is mandatory for the v2.1 code-generation gate.');
end

native = build_AURORA_VX_native_avionics(projectRoot);
supervisor = build_AURORA_VX_stateflow_supervisor(projectRoot);
models = [string(native.ModelName);string(supervisor.ModelName)];
modelPaths = [string(native.ModelPath);string(supervisor.ModelPath)];
Simulink.fileGenControl('set','CodeGenFolder',codeFolder, ...
    'CacheFolder',cacheFolder);

buildSeconds = zeros(numel(models),1);
sourceFiles = zeros(numel(models),1);
headerFiles = zeros(numel(models),1);
totalBytes = zeros(numel(models),1);
artifactLists = cell(numel(models),1);

for index = 1:numel(models)
    before = fileInventory(codeFolder);
    load_system(modelPaths(index));
    switchTarget(models(index),'ert.tlc',[]);
    set_param(models(index), ...
        'SolverType','Fixed-step', ...
        'Solver','FixedStepDiscrete', ...
        'GenCodeOnly','on', ...
        'GenerateReport','on', ...
        'LaunchReport','off', ...
        'CodeInterfacePackaging','Reusable function', ...
        'SupportNonFinite','off', ...
        'DefaultParameterBehavior','Inlined');
    start = tic;
    slbuild(models(index),'StandaloneCoderTarget', ...
        GenerateCodeOnly=true,OpenBuildStatusAutomatically=false);
    buildSeconds(index) = toc(start);
    close_system(models(index),0);

    after = fileInventory(codeFolder);
    newPaths = setdiff(after.Path,before.Path,'stable');
    newFiles = after(ismember(after.Path,newPaths),:);
    sourceFiles(index) = sum(endsWith(newFiles.Path,'.c', ...
        'IgnoreCase',true));
    headerFiles(index) = sum(endsWith(newFiles.Path,'.h', ...
        'IgnoreCase',true));
    totalBytes(index) = sum(newFiles.Bytes);
    artifactLists{index} = newFiles.Path;
end

component = cellstr(models);
results = table(component,cellstr(modelPaths),buildSeconds,sourceFiles, ...
    headerFiles,totalBytes,artifactLists, ...
    'VariableNames',{'Component','ModelPath','BuildSeconds', ...
    'CFilesGenerated','HeaderFilesGenerated','GeneratedBytes', ...
    'GeneratedArtifacts'});

report = struct;
report.Components = results;
report.CodeFolder = codeFolder;
report.TotalBuildSeconds = sum(buildSeconds);
report.TotalGeneratedBytes = sum(totalBytes);
% Backward-compatible field consumed by the timing and HTML report gates.
report.TotalGeneratedBytesProxy = report.TotalGeneratedBytes;
report.ManualSourceEditsRequired = false;
report.Passed = all(buildSeconds > 0) && all(sourceFiles > 0) && ...
    all(headerFiles > 0) && all(totalBytes > 0);
report.EvidenceLevel = [ ...
    'ERT host C generation from model sources; no target deployment or ' ...
    'processor WCET claim'];
report.GeneratedAt = datetime('now');
writetable(results,fullfile(outputFolder,'code_generation_summary.csv'));
save(fullfile(outputFolder,'code_generation_gate.mat'),'report');
if ~report.Passed
    error('AURORA:CodeGenerationFailed', ...
        'Generated-code evidence is incomplete.');
end
end

function resetFolder(folder)
if isfolder(folder), rmdir(folder,'s'); end
mkdir(folder);
end

function inventory = fileInventory(rootFolder)
files = dir(fullfile(rootFolder,'**','*'));
files = files(~[files.isdir]);
path = strings(numel(files),1);
bytes = zeros(numel(files),1);
for index = 1:numel(files)
    path(index) = string(fullfile(files(index).folder,files(index).name));
    bytes(index) = files(index).bytes;
end
inventory = table(path,bytes,'VariableNames',{'Path','Bytes'});
end
