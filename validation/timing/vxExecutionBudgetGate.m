function report = vxExecutionBudgetGate()
%VXEXECUTIONBUDGETGATE Host execution proxy and software resource budget.
%
% This gate is not target WCET evidence. It verifies that desktop normal and
% SIL execution are comfortably below the declared 20 ms position-loop period,
% and that generated-source size remains inside the declared ROM proxy budget.

projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','timing');
if ~isfolder(outputFolder), mkdir(outputFolder); end
configuration=vxDefaultConfiguration("nominal");
period=configuration.software.positionPeriod;
budget=period*configuration.software.executionBudgetFraction;

[~,inputs,~]=vxGenerateAvionicsQualificationSet(1000,21092026);
referenceFunction=@()runReferenceBatch(inputs);
referenceSeconds=timeit(referenceFunction);
referencePerSample=referenceSeconds/size(inputs,1);

silArtifact=fullfile(projectRoot,'results','sil','sil_comparison.mat');
if ~isfile(silArtifact), vxRunSILComparison(); end
loaded=load(silArtifact,'report');
silPerSample=loaded.report.SILSecondsPerSample;

codeArtifact=fullfile(projectRoot,'results','codegen','code_generation_gate.mat');
if ~isfile(codeArtifact), vxCodeGenerationGate(); end
loadedCode=load(codeArtifact,'report');
generatedBytes=loadedCode.report.TotalGeneratedBytesProxy;

report=struct;
report.DeclaredPeriod_s=period;
report.DeclaredExecutionBudget_s=budget;
report.ReferenceSecondsPerSample=referencePerSample;
report.SILSecondsPerSample=silPerSample;
report.GeneratedBytesProxy=generatedBytes;
report.ROMBudgetBytes=configuration.software.romBudgetBytes;
report.ReferenceBudgetFraction=referencePerSample/period;
report.SILBudgetFraction=silPerSample/period;
report.EvidenceLevel='Host execution proxy only; target WCET remains a PIL/HIL gate';
report.Passed=referencePerSample<budget && silPerSample<budget && ...
    generatedBytes<configuration.software.romBudgetBytes;
report.GeneratedAt=datetime('now');
save(fullfile(outputFolder,'execution_budget_gate.mat'),'report');
if ~report.Passed
    error('AURORA:ExecutionBudgetFailed','Host software budget gate failed.');
end
end

function checksum=runReferenceBatch(inputs)
checksum=0;
for index=1:size(inputs,1)
    output=vxMilCoreVector(inputs(index,:)');
    checksum=checksum+sum(output); %#ok<NASGU>
end
end
