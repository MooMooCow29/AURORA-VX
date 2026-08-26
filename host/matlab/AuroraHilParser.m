classdef AuroraHilParser < handle
    %AURORAHILPARSER Incremental parser with noise resynchronisation.
    properties
        Buffer uint8 = uint8.empty(0,1)
        FramesOk uint32 = 0
        CrcErrors uint32 = 0
        LengthErrors uint32 = 0
        VersionErrors uint32 = 0
        DiscardedBytes uint32 = 0
    end
    methods
        function frames=feed(parser,bytes)
            constants=vxHilProtocolConstants();
            parser.Buffer=[parser.Buffer;uint8(bytes(:))];
            frames={};
            while true
                if numel(parser.Buffer)<2, return; end
                syncIndex=find(parser.Buffer(1:end-1)==constants.Sync(1) & ...
                    parser.Buffer(2:end)==constants.Sync(2),1,'first');
                if isempty(syncIndex)
                    keep=parser.Buffer(end)==constants.Sync(1);
                    parser.DiscardedBytes=parser.DiscardedBytes+uint32(numel(parser.Buffer)-keep);
                    if keep, parser.Buffer=parser.Buffer(end); else, parser.Buffer=uint8.empty(0,1); end
                    return;
                end
                if syncIndex>1
                    parser.DiscardedBytes=parser.DiscardedBytes+uint32(syncIndex-1);
                    parser.Buffer(1:syncIndex-1)=[];
                end
                if numel(parser.Buffer)<constants.HeaderBytes, return; end
                payloadLength=double(typecast(uint8(parser.Buffer(7:8)),'uint16'));
                if payloadLength>constants.MaximumPayloadBytes
                    parser.LengthErrors=parser.LengthErrors+1;
                    parser.Buffer(1:2)=[];
                    continue;
                end
                total=constants.HeaderBytes+payloadLength+constants.CrcBytes;
                if numel(parser.Buffer)<total, return; end
                raw=parser.Buffer(1:total);
                parser.Buffer(1:total)=[];
                if raw(3)~=constants.Version
                    parser.VersionErrors=parser.VersionErrors+1;
                    continue;
                end
                received=typecast(uint8(raw(end-1:end)),'uint16');
                calculated=vxHilCrc16(raw(3:end-2));
                if received~=calculated
                    parser.CrcErrors=parser.CrcErrors+1;
                    continue;
                end
                frame=struct;
                frame.Version=raw(3);
                frame.MessageId=raw(4);
                frame.Flags=raw(5);
                frame.PayloadLength=payloadLength;
                frame.Sequence=typecast(uint8(raw(9:12)),'uint32');
                frame.Tick=typecast(uint8(raw(13:16)),'uint32');
                frame.Payload=raw(constants.HeaderBytes+1:end-2);
                frames{end+1}=frame; %#ok<AGROW>
                parser.FramesOk=parser.FramesOk+1;
            end
        end
    end
end
