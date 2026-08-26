function dictionaryPath = build_AURORA_VX_dictionary(projectRoot)
%BUILD_AURORA_VX_DICTIONARY Create the shared design-data dictionary.
if nargin<1, projectRoot=fileparts(fileparts(mfilename('fullpath'))); end
if ~license('test','Simulink')
    error('AURORA:SimulinkUnavailable','Simulink is required to create a data dictionary.');
end

dictionaryPath=fullfile(projectRoot,'data','AURORA_VX_DataDictionary.sldd');
if isfile(dictionaryPath), delete(dictionaryPath); end
dictionary=Simulink.data.dictionary.create(dictionaryPath);
cleanup=onCleanup(@()close(dictionary));
designData=getSection(dictionary,'Design Data');

interfaces=define_AURORA_VX_interfaces();
names=fieldnames(interfaces);
for index=1:numel(names)
    addEntry(designData,names{index},interfaces.(names{index}));
end

configuration=vxDefaultConfiguration("combined");
addEntry(designData,'AURORA_VX_Configuration',configuration);

sampleTimes={
    'AURORA_VX_TsBase',configuration.runtime.baseSampleTime
    'AURORA_VX_TsAttitude',0.005
    'AURORA_VX_TsPosition',0.02
    'AURORA_VX_TsMission',0.10
    'AURORA_VX_TsTelemetry',0.05};
for index=1:size(sampleTimes,1)
    parameter=Simulink.Parameter(sampleTimes{index,2});
    parameter.DataType='double';
    parameter.CoderInfo.StorageClass='Auto';
    addEntry(designData,sampleTimes{index,1},parameter);
end
saveChanges(dictionary);
fprintf('Created data dictionary:\n%s\n',dictionaryPath);
end
