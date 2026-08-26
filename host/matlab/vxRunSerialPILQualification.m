function report = vxRunSerialPILQualification(portName,numberOfSamples)
%VXRUNSERIALPILQUALIFICATION Run physical-target vector equivalence.
if nargin<2, numberOfSamples=1000; end
projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','serial_pil');
if ~isfolder(outputFolder), mkdir(outputFolder); end
link=AuroraHilLink(portName,921600);
cleanup=onCleanup(@()delete(link));
[~,inputs,expected]=vxGenerateAvionicsQualificationSet(numberOfSamples,22062026);
actual=zeros(size(expected)); execution=zeros(numberOfSamples,1); status=zeros(numberOfSamples,1,'uint32');
for index=1:numberOfSamples
    result=link.step(inputs(index,:).',index);
    actual(index,:)=result.Output(:).';
    execution(index)=double(result.Execution_ns);
    status(index)=result.Status;
end
difference=actual-expected;
channelMaximum=max(abs(difference),[],1);
tolerance=[1e-5*ones(1,6) 5e-5*ones(1,4) ones(1,4) 3e-3*ones(1,4)];
report=struct;
report.Samples=numberOfSamples;
report.ChannelMaximum=channelMaximum;
report.ChannelTolerance=tolerance;
report.ExecutionP95_ns=prctile(execution,95);
report.ExecutionMaximum_ns=max(execution);
report.DeadlineStatusCount=sum(bitand(status,vxHilProtocolConstants().Status.DEADLINE_MISS)~=0);
report.Passed=all(channelMaximum<=tolerance) && report.DeadlineStatusCount==0;
report.ClaimBoundary='Physical processor equivalence only when portName addresses a real target.';
save(fullfile(outputFolder,'serial_pil_qualification.mat'),'report','inputs','expected','actual','difference','execution','status');
if ~report.Passed, error('AURORA:SerialPIL','Physical PIL qualification failed.'); end
end
