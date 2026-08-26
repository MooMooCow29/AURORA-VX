function report = vxPhysicalHardwareGate(portName)
%VXPHYSICALHARDWAREGATE Final physical-PIL and closed-loop HIL promotion gate.
%
% This gate is deliberately not part of the desktop release-candidate task.
% It requires a real serial target. AURORA_HIL_PORT may supply the port.
if nargin<1 || strlength(string(portName))==0
    portName=string(getenv('AURORA_HIL_PORT'));
end
if strlength(portName)==0
    error('AURORA:HardwarePort','Provide a real target port or set AURORA_HIL_PORT.');
end
projectRoot=AURORA_VX_startup();
pil=vxRunSerialPILQualification(portName,5000);
hil=vxRunClosedLoopHardwareHIL(portName,"combined");
report=struct;
report.Port=portName;
report.PILPassed=pil.Passed;
report.HILMissionComplete=hil.MissionComplete;
report.ExecutionP95_ns=pil.ExecutionP95_ns;
report.ExecutionMaximum_ns=pil.ExecutionMaximum_ns;
report.Passed=report.PILPassed && report.HILMissionComplete;
report.GeneratedAt=datetime('now');
outputFolder=fullfile(projectRoot,'results','physical_hardware');
if ~isfolder(outputFolder), mkdir(outputFolder); end
save(fullfile(outputFolder,'physical_hardware_gate.mat'),'report','pil','hil','-v7.3');
if ~report.Passed, error('AURORA:PhysicalHardware','Physical hardware gate failed.'); end
end
