function tests=test_vxInterfaces
tests=functiontests(localfunctions);
end
function interfaceObjectsExist(testCase)
if ~license('test','Simulink'), return; end
interfaces=define_AURORA_VX_interfaces();
required={'AURORA_VX_SensorBus','AURORA_VX_StateEstimateBus',...
    'AURORA_VX_GuidanceBus','AURORA_VX_ActuatorBus','AURORA_VX_HealthBus'};
for index=1:numel(required)
    verifyTrue(testCase,isfield(interfaces,required{index}));
    verifyClass(testCase,interfaces.(required{index}),'Simulink.Bus');
end
end
