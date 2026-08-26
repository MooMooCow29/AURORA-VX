function reportPath = vxGenerateReleaseReport()
%VXGENERATERELEASEREPORT Generate v2.2 desktop and hardware release states.
projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','release_report');
if ~isfolder(outputFolder), mkdir(outputFolder); end
reportPath=fullfile(outputFolder,'AURORA_VX_release_report.html');

specification={ ...
'MATLAB syntax and Code Analyzer','results/syntax/syntax_gate.mat','report','Passed'; ...
'MATLAB unit/integration/system tests','results/tests/test_gate.mat','report','GatePassed'; ...
'MATLAB UI rendering','results/ui/ui_render.mat','report','Passed'; ...
'Simulink project/dictionary/model builders','results/simulink/simulink_builder_validation.mat','report','Passed'; ...
'Statistical ESKF qualification','results/eskf/eskf_qualification.mat','report','Passed'; ...
'Shared-reference MIL infrastructure','results/mil/mil_comparison.mat','report','Passed'; ...
'Requirements traceability','results/traceability/traceability_audit.mat','report','Passed'; ...
'Randomised closed-loop fault campaign','results/fault_campaign/fault_campaign.mat','report','Passed'; ...
'Independent native avionics models','results/native_models/native_models_validation.mat','report','Passed'; ...
'Stateflow mission supervisor','results/stateflow/stateflow_validation.mat','report','Passed'; ...
'Independent native MIL equivalence','results/native_mil/native_mil_comparison.mat','report','Passed'; ...
'Model and Stateflow structural coverage','results/coverage/coverage_gate.mat','report','Passed'; ...
'Embedded C code generation','results/codegen/code_generation_gate.mat','report','Passed'; ...
'Normal-versus-SIL equivalence','results/sil/sil_comparison.mat','report','Passed'; ...
'Host execution and resource budget','results/timing/execution_budget_gate.mat','report','Passed'; ...
'MATLAB HIL protocol codec','results/hil_protocol/hil_protocol_gate.mat','report','Passed'; ...
'Compiled POSIX controller-process qualification','results/posix_pil/posix_pil_gate.mat','report','passed'; ...
'Physical-target integration readiness','results/hardware_readiness/hardware_readiness_gate.mat','report','Passed'};

numberOfGates=size(specification,1);
gate=strings(numberOfGates,1); evidence=strings(numberOfGates,1);
state=strings(numberOfGates,1); detail=strings(numberOfGates,1);
passed=false(numberOfGates,1); present=false(numberOfGates,1);
for index=1:numberOfGates
    gate(index)=string(specification{index,1}); evidence(index)=string(specification{index,2});
    artifactPath=fullfile(projectRoot,specification{index,2});
    present(index)=isfile(artifactPath);
    if ~present(index), state(index)="MISSING"; detail(index)="Evidence artifact was not generated."; continue; end
    try
        loaded=load(artifactPath,specification{index,3}); payload=loaded.(specification{index,3});
        passed(index)=logical(payload.(specification{index,4}));
        if passed(index), state(index)="PASS"; else, state(index)="FAIL"; end
        detail(index)=gateDetail(index,payload);
    catch exception
        state(index)="UNREADABLE"; detail(index)=string(exception.message);
    end
end
candidatePassed=all(present & passed);

physicalPath=fullfile(projectRoot,'results','physical_hardware','physical_hardware_gate.mat');
physicalPresent=isfile(physicalPath); physicalPassed=false; physicalDetail="Real target evidence not generated.";
if physicalPresent
    try
        loaded=load(physicalPath,'report'); physicalPassed=logical(loaded.report.Passed);
        physicalDetail=sprintf('PIL=%d; closed-loop mission=%d; execution P95 %.0f ns.', ...
            loaded.report.PILPassed,loaded.report.HILMissionComplete,loaded.report.ExecutionP95_ns);
    catch exception
        physicalDetail="Unreadable: "+string(exception.message);
    end
end
hardwareReleasePassed=candidatePassed && physicalPresent && physicalPassed;
results=table(gate,evidence,present,passed,state,detail, ...
    'VariableNames',{'Gate','Evidence','Present','Passed','State','Detail'});
writetable(results,fullfile(outputFolder,'release_gate_summary.csv'));
save(fullfile(outputFolder,'release_gate_summary.mat'),'results','candidatePassed', ...
    'physicalPresent','physicalPassed','hardwareReleasePassed');

fid=fopen(reportPath,'w');
if fid<0, error('AURORA:ReportOpenFailed','Unable to create release report.'); end
cleanup=onCleanup(@()fclose(fid));
fprintf(fid,'<!doctype html><html><head><meta charset="utf-8">');
fprintf(fid,'<title>AURORA-VX v2.2 PIL/HIL Assurance</title>');
fprintf(fid,['<style>body{font-family:Arial,sans-serif;max-width:1220px;margin:40px auto;' ...
'line-height:1.45;color:#17212b;padding:0 18px}h1,h2{color:#12344d}' ...
'.pass{color:#147a3d;font-weight:bold}.fail{color:#b42318;font-weight:bold}' ...
'.pending{color:#9a6700;font-weight:bold}code{background:#eef2f5;padding:2px 5px;' ...
'border-radius:3px}table{border-collapse:collapse;width:100%%}td,th{border:1px solid #ccd5dc;' ...
'padding:8px;text-align:left;vertical-align:top}th{background:#edf3f7}' ...
'.banner{padding:14px;border-radius:5px;background:#eef4f7}</style></head><body>']);
fprintf(fid,'<h1>AURORA-VX 2.2.0-rc1 PIL/HIL Assurance</h1>');
fprintf(fid,'<div class="banner"><strong>Configuration:</strong> CFG-VX-2P2-HIL<br>');
fprintf(fid,'PUBLIC / SYNTHETIC / NON-FLIGHT / NOT CERTIFIED</div>');
fprintf(fid,'<p>Generated: %s</p>',char(datetime('now')));
fprintf(fid,'<h2>Desktop release-candidate gates</h2><table><tr><th>Gate</th><th>Evidence</th><th>Status</th><th>Details</th></tr>');
for index=1:numberOfGates
    cssClass='fail'; if state(index)=="PASS", cssClass='pass'; elseif state(index)=="MISSING" || state(index)=="UNREADABLE", cssClass='pending'; end
    fprintf(fid,['<tr><td>%s</td><td><code>%s</code></td><td class="%s">%s</td><td>%s</td></tr>'], ...
        htmlEscape(gate(index)),htmlEscape(evidence(index)),cssClass,htmlEscape(state(index)),htmlEscape(detail(index)));
end
fprintf(fid,'</table><h2>Desktop release-candidate state</h2>');
if candidatePassed
    fprintf(fid,'<p class="pass">PASS — all desktop v2.2 release-candidate gates are present and passing.</p>');
else
    fprintf(fid,'<p class="fail">NOT RELEASED — one or more desktop gates are missing, unreadable or failed.</p>');
end
fprintf(fid,'<h2>Physical hardware promotion</h2>');
if hardwareReleasePassed
    fprintf(fid,'<p class="pass">PASS — physical processor equivalence and closed-loop HIL evidence are present.</p>');
elseif physicalPresent
    fprintf(fid,'<p class="fail">FAIL — physical evidence exists but is not passing. %s</p>',htmlEscape(physicalDetail));
else
    fprintf(fid,'<p class="pending">PENDING — connect a target and run <code>buildtool hardwareRelease</code>.</p>');
end
fprintf(fid,['<h2>Claim boundaries</h2><p>The POSIX target is independently compiled C in a separate process and ' ...
'uses the final binary protocol. It is a strong controller-in-loop surrogate, but it is not evidence from an ' ...
'STM32 processor. Host timing is not microcontroller WCET. Physical PIL and HIL may be claimed only after ' ...
'<code>results/physical_hardware/physical_hardware_gate.mat</code> exists and passes.</p></body></html>']);
end

function output=gateDetail(index,payload)
switch index
case 1, output=sprintf('%d files; %d parse errors; %d findings.',payload.FilesAnalysed,payload.ParseErrors,payload.TotalIssues);
case 2, output=sprintf('%d/%d passed; %d failed; %d incomplete.',payload.Passed,payload.Total,payload.Failed,payload.Incomplete);
case 3, output=sprintf('UI image %d x %d pixels.',payload.Width,payload.Height);
case 4, output=sprintf('%d/%d generated models updated.',sum(payload.Models.CompilePassed),height(payload.Models));
case 5, output=sprintf('%d trials; outage P95 %.3f m; outlier rejection %.2f%%.',payload.Trials,payload.MaxOutageError_m.P95,100*payload.OutlierRejectionRate);
case 6, output=sprintf('%d samples; abs %.3e; rel %.3e.',payload.Samples,payload.AbsoluteMaximum,payload.RelativeMaximum);
case 7, output=sprintf('%d implemented requirements mapped.',payload.ImplementedRequirements);
case 8, output=sprintf('%d runs; mission success %.2f%%; latency P95 %.3f s.',payload.Runs,100*payload.MissionSuccessRate,payload.DetectionLatencyP95);
case 9, output=sprintf('Independent=%d; interface %d -> %d.',payload.IndependentImplementation,payload.InputWidth,payload.OutputWidth);
case 10, output=sprintf('%d transitions; visited modes %s.',payload.TransitionCount,mat2str(payload.VisitedModes));
case 11, output=sprintf('%d samples; abs %.3e; rel %.3e.',payload.Samples,payload.AbsoluteMaximum,payload.RelativeMaximum);
case 12, output=sprintf('Native D/C/MCDC %.1f/%.1f/%.1f%%; Stateflow %.1f/%.1f/%.1f%%.',100*payload.NativeDecisionPercent,100*payload.NativeConditionPercent,100*payload.NativeMCDCPercent,100*payload.StateflowDecisionPercent,100*payload.StateflowConditionPercent,100*payload.StateflowMCDCPercent);
case 13, output=sprintf('%d components; %.0f byte source proxy; %.2f s build.',height(payload.Components),payload.TotalGeneratedBytesProxy,payload.TotalBuildSeconds);
case 14, output=sprintf('%d samples; abs %.3e; rel %.3e; %.3e s/sample.',payload.Samples,payload.AbsoluteMaximum,payload.RelativeMaximum,payload.SILSecondsPerSample);
case 15, output=sprintf('Reference %.2f%% period; SIL %.2f%% period; source proxy %.0f bytes.',100*payload.ReferenceBudgetFraction,100*payload.SILBudgetFraction,payload.GeneratedBytesProxy);
case 16, output=sprintf('Known CRC=%d; round trip=%d; corruption rejected=%d; recovery=%d.',payload.KnownCrcPassed,payload.RoundTripPassed,payload.CrcRejected,payload.RecoveryPassed);
case 17, output=sprintf('%d samples; execution P99 %.0f ns; protocol faults %d/%d.',payload.samples,payload.execution_ns.p99,sum(structfun(@logical,payload.fault_tests)),numel(fieldnames(payload.fault_tests)));
case 18, output=sprintf('%d/%d artifacts present; physical PIL and HIL intentionally pending.',sum(payload.Present),numel(payload.Present));
otherwise, output="Evidence read successfully.";
end
end

function output=htmlEscape(input)
output=char(string(input)); output=strrep(output,'&','&amp;'); output=strrep(output,'<','&lt;');
output=strrep(output,'>','&gt;'); output=strrep(output,'"','&quot;'); output=strrep(output,'''','&#39;');
end
