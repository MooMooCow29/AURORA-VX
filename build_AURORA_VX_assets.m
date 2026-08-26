function report = build_AURORA_VX_assets()
%BUILD_AURORA_VX_ASSETS Create project, dictionary and Simulink architecture.
projectRoot = AURORA_VX_startup();
report = struct;
report.Project = create_AURORA_VX_project(projectRoot);
if license('test','Simulink')
    report.Dictionary = build_AURORA_VX_dictionary(projectRoot);
    report.Models = build_AURORA_VX_models(projectRoot);
else
    report.Dictionary = "Skipped: Simulink licence not available";
    report.Models = "Skipped: Simulink licence not available";
end
report.GeneratedAt = datetime('now');
disp(report);
end
