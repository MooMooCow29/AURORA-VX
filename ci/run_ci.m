function report = run_ci()
%RUN_CI Desktop continuous-integration entry point.
projectRoot=AURORA_VX_startup();
timestamp=char(datetime('now','Format','yyyyMMdd_HHmmss'));
artifactFolder=fullfile(projectRoot,'results',['CI_' timestamp]);
mkdir(artifactFolder);

report=struct;
report.StartedAt=datetime('now');
report.MATLABRelease=version('-release');
report.Platform=computer;
try
    report.Tests=run_vx_tests();
    writetable(report.Tests,fullfile(artifactFolder,'test_summary.csv'));
    if license('test','Simulink')
        report.Dictionary=build_AURORA_VX_dictionary(projectRoot);
        report.Models=build_AURORA_VX_models(projectRoot);
    else
        report.Dictionary="Skipped";
        report.Models="Skipped";
    end
    nominal=vxDefaultConfiguration("nominal");
    nominal.runtime.realTimeFactor=0;
    report.NominalEvidence=vxExportEvidence(vxSimulateMission(nominal),artifactFolder);
    combined=vxDefaultConfiguration("combined");
    combined.runtime.realTimeFactor=0;
    report.CombinedEvidence=vxExportEvidence(vxSimulateMission(combined),artifactFolder);
    report.Passed=true;
catch exception
    report.Passed=false;
    report.Exception=getReport(exception,'extended','hyperlinks','off');
    fid=fopen(fullfile(artifactFolder,'failure.txt'),'w');
    fprintf(fid,'%s',report.Exception);
    fclose(fid);
    rethrow(exception);
end
report.CompletedAt=datetime('now');
save(fullfile(artifactFolder,'ci_report.mat'),'report');
fprintf('CI evidence written to:\n%s\n',artifactFolder);
end
