function report = vxRenderUISnapshot()
%VXRENDERUISNAPSHOT Execute the UI and export a representative fault state.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','ui');
if ~isfolder(outputFolder), mkdir(outputFolder); end

app = AuroraVXConsole();
cleanup = onCleanup(@()delete(app));
result = app.renderQualificationState();
drawnow;
pause(0.5);
imagePath = fullfile(outputFolder,'AURORA_VX_console.png');
exportapp(app.Figure,imagePath);

info = imfinfo(imagePath);
report = struct( ...
    'Passed',isfile(imagePath) && info.Width>1000 && info.Height>500, ...
    'ImagePath',imagePath, ...
    'Width',info.Width, ...
    'Height',info.Height, ...
    'SnapshotTime_s',result.Log.time(end), ...
    'MissionMode',result.FinalMission.mode, ...
    'NavigationMode',result.FinalEstimator.navigationMode, ...
    'RotorConfirmed',result.FinalHealth.rotorConfirmed, ...
    'GeneratedAt',datetime('now'));
save(fullfile(outputFolder,'ui_render.mat'),'report');
if ~report.Passed
    error('AURORA:UIRenderFailed','The UI snapshot was not rendered correctly.');
end
end
