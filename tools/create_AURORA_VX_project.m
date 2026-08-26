function projectLocation = create_AURORA_VX_project(projectRoot)
%CREATE_AURORA_VX_PROJECT Create or open a MATLAB Project definition.
if nargin<1, projectRoot=fileparts(fileparts(mfilename('fullpath'))); end

projectDefinitionFolder=fullfile(projectRoot,'resources','project');
if isfolder(projectDefinitionFolder)
    project=openProject(projectRoot);
    projectLocation=project.RootFolder;
    fprintf('Existing MATLAB Project opened:\n%s\n',projectLocation);
    return;
end

project=matlab.project.createProject(projectRoot);
addFolderIncludingChildFiles(project,projectRoot);

pathFolders={'app','config','data','interfaces','models','models/builders',...
    'src/control','src/energy','src/estimation','src/health','src/math',...
    'src/mission','src/plant','src/sensors','src/simulation',...
    'src/verification','tests','tests/unit','tests/integration',...
    'tests/system','tools','validation/syntax','validation/tests',...
    'validation/ui','validation/simulink','validation/eskf','validation/mil',...
    'validation/requirements','validation/fault_campaign','validation/report'};
for index=1:numel(pathFolders)
    folder=fullfile(projectRoot,pathFolders{index});
    if isfolder(folder), addPath(project,folder); end
end
addStartupFile(project,fullfile(projectRoot,'AURORA_VX_startup.m'));
project.Name='AURORA-VX';
project.Description=['Requirements-driven civilian eVTOL digital-twin and '...
    'verification demonstrator.'];
projectLocation=project.RootFolder;
fprintf('Created MATLAB Project at:\n%s\n',projectLocation);
end
