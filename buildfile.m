function plan = buildfile
%BUILDFILE AURORA-VX v2.2 PIL/HIL assurance pipeline.
%
% Desktop release-candidate gate:
%   buildtool release
%
% Physical promotion gate with a connected target:
%   AURORA_HIL_PORT=<port> buildtool hardwareRelease

% Bootstrap the repository before any build task executes.
projectRoot = fileparts(mfilename('fullpath'));
addpath(projectRoot,'-begin');
AURORA_VX_startup();

plan=buildplan(localfunctions);
plan.DefaultTasks="release";
plan("nativeModels").Dependencies="simulink";
plan("stateflow").Dependencies="nativeModels";
plan("nativeMIL").Dependencies=["nativeModels" "stateflow"];
plan("coverage").Dependencies=["nativeMIL" "stateflow"];
plan("codegen").Dependencies="nativeMIL";
plan("sil").Dependencies=["codegen" "nativeMIL"];
plan("timing").Dependencies="sil";
plan("posixPIL").Dependencies="protocol";
plan("hardwareReadiness").Dependencies="protocol";
plan("report").Dependencies=["syntax" "tests" "ui" "simulink" ...
    "eskf" "mil" "traceability" "faultCampaign" "nativeModels" ...
    "stateflow" "nativeMIL" "coverage" "codegen" "sil" "timing" ...
    "protocol" "posixPIL" "hardwareReadiness"];
plan("release").Dependencies="report";
plan("physicalHardware").Dependencies=["protocol" "hardwareReadiness"];
plan("hardwareRelease").Dependencies=["report" "physicalHardware"];
end

function syntaxTask(~), vxSyntaxGate; end
function testsTask(~), vxTestGate; end
function uiTask(~), vxRenderUISnapshot; end
function simulinkTask(~), vxValidateSimulinkBuilders; end
function eskfTask(~), vxRunESKFMonteCarlo(100); end
function milTask(~), vxRunMILComparison; end
function traceabilityTask(~), vxTraceabilityAudit; end
function faultCampaignTask(~), vxRunFaultCampaign(40); end
function nativeModelsTask(~), vxValidateNativeAvionicsModels; end
function stateflowTask(~), vxValidateStateflowSupervisor; end
function nativeMILTask(~), vxRunNativeMILComparison; end
function coverageTask(~), vxRunCoverageGate; end
function codegenTask(~), vxCodeGenerationGate; end
function silTask(~), vxRunSILComparison; end
function timingTask(~), vxExecutionBudgetGate; end
function protocolTask(~), vxHilProtocolGate; end
function posixPILTask(~), vxPosixPILGate(5000); end
function hardwareReadinessTask(~), vxHardwareReadinessGate; end
function physicalHardwareTask(~), vxPhysicalHardwareGate; end
function reportTask(~), vxGenerateReleaseReport; end
function releaseTask(~)
fprintf('\nAURORA-VX v2.2 desktop PIL/HIL release-candidate pipeline completed.\n');
end
function hardwareReleaseTask(~)
vxGenerateReleaseReport;
fprintf('\nAURORA-VX v2.2 physical hardware promotion pipeline completed.\n');
end
