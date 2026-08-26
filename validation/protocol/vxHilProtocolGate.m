function report = vxHilProtocolGate()
%VXHILPROTOCOLGATE Validate MATLAB framing, CRC and stream recovery.
projectRoot=AURORA_VX_startup();
outputFolder=fullfile(projectRoot,'results','hil_protocol');
if ~isfolder(outputFolder), mkdir(outputFolder); end
constants=vxHilProtocolConstants();
knownCrc=vxHilCrc16(uint8('123456789'));
knownCrcPassed=knownCrc==uint16(hex2dec('29B1'));
payload=uint8(mod(0:99,256)).';
encoded=vxHilEncodeFrame(constants.Message.SENSOR_VECTOR,uint32(42),uint32(900),payload,uint8(3));
parser=AuroraHilParser();
frames={};
chunks={uint8([1 2 3 4]),encoded(1:7),encoded(8:41),encoded(42:end)};
for index=1:numel(chunks)
    decoded=parser.feed(chunks{index});
    frames=[frames decoded]; %#ok<AGROW>
end
roundTripPassed=numel(frames)==1 && frames{1}.MessageId==constants.Message.SENSOR_VECTOR && ...
    frames{1}.Sequence==uint32(42) && frames{1}.Tick==uint32(900) && ...
    isequal(frames{1}.Payload,payload);
corrupted=encoded; corrupted(end)=bitxor(corrupted(end),uint8(128));
crcParser=AuroraHilParser();
crcFrames=crcParser.feed(corrupted);
crcRejected=isempty(crcFrames) && crcParser.CrcErrors==1;
recoveryFrames=crcParser.feed([uint8('noise').';encoded]);
recoveryPassed=numel(recoveryFrames)==1 && recoveryFrames{1}.Sequence==uint32(42);
report=struct;
report.KnownCrc=knownCrc;
report.KnownCrcPassed=knownCrcPassed;
report.RoundTripPassed=roundTripPassed;
report.CrcRejected=crcRejected;
report.RecoveryPassed=recoveryPassed;
report.DiscardedBytes=parser.DiscardedBytes+crcParser.DiscardedBytes;
report.Passed=knownCrcPassed && roundTripPassed && crcRejected && recoveryPassed;
report.GeneratedAt=datetime('now');
save(fullfile(outputFolder,'hil_protocol_gate.mat'),'report');
if ~report.Passed, error('AURORA:HILProtocolGate','HIL protocol gate failed.'); end
end
