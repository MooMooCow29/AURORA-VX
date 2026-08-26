function report = vxTraceabilityAudit()
%VXTRACEABILITYAUDIT Check requirement hierarchy, tests and evidence mapping.

projectRoot = AURORA_VX_startup();
outputFolder = fullfile(projectRoot,'results','traceability');
if ~isfolder(outputFolder), mkdir(outputFolder); end
requirements = readtable(fullfile(projectRoot,'requirements','requirements_v2.csv'), ...
    'TextType','string');
map = readtable(fullfile(projectRoot,'requirements','verification_map.csv'), ...
    'TextType','string');
requirements.ParentID=fillmissing(requirements.ParentID,'constant',"");

implemented = requirements.Status=="Implemented";
implementedIds = requirements.RequirementID(implemented);
missingMap = setdiff(implementedIds,unique(map.RequirementID));
unknownMapped = setdiff(unique(map.RequirementID),requirements.RequirementID);

parentIds = requirements.ParentID(requirements.ParentID~="");
missingParents = setdiff(parentIds,requirements.RequirementID);

testExists = false(height(map),1);
for index=1:height(map)
    testExists(index) = isfile(fullfile(projectRoot,map.TestArtifact(index)));
end
map.TestExists = testExists;

report = struct;
report.ImplementedRequirements = numel(implementedIds);
report.MissingVerificationMap = missingMap;
report.UnknownMappedRequirements = unknownMapped;
report.MissingParents = missingParents;
report.MissingTestArtifacts = map(~map.TestExists,:);
report.Passed = isempty(missingMap) && isempty(unknownMapped) && ...
    isempty(missingParents) && all(testExists);
report.GeneratedAt = datetime('now');

writetable(map,fullfile(outputFolder,'verified_map.csv'));
save(fullfile(outputFolder,'traceability_audit.mat'),'report');
if ~report.Passed
    error('AURORA:TraceabilityFailed','Traceability gaps are present.');
end
end
