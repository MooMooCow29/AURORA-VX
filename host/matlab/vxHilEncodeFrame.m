function encoded = vxHilEncodeFrame(messageId,sequence,tick,payload,flags)
%VXHILENCODEFRAME Encode one versioned AURORA HIL frame.
if nargin<5, flags=uint8(0); end
constants=vxHilProtocolConstants();
payload=uint8(payload(:));
if numel(payload)>constants.MaximumPayloadBytes
    error('AURORA:HILPayload','Payload exceeds %d bytes.',constants.MaximumPayloadBytes);
end
header=zeros(constants.HeaderBytes,1,'uint8');
header(1:2)=constants.Sync(:);
header(3)=constants.Version;
header(4)=uint8(messageId);
header(5)=uint8(flags);
header(6)=uint8(0);
header(7:8)=typecast(uint16(numel(payload)),'uint8');
header(9:12)=typecast(uint32(sequence),'uint8');
header(13:16)=typecast(uint32(tick),'uint8');
crc=vxHilCrc16([header(3:end);payload]);
encoded=[header;payload;typecast(crc,'uint8').'];
end
