classdef AuroraHilLink < handle
    %AURORAHILLINK Versioned serial transport for physical PIL/HIL targets.
    properties
        Port
        Parser AuroraHilParser
        Sequence uint32 = 1
        Timeout_s double = 0.5
        Statistics struct
    end
    methods
        function link=AuroraHilLink(portName,baudRate)
            if nargin<2, baudRate=921600; end
            link.Port=serialport(portName,baudRate,'Timeout',link.Timeout_s);
            flush(link.Port);
            link.Parser=AuroraHilParser();
            link.Statistics=struct('FramesSent',0,'FramesReceived',0, ...
                'Timeouts',0,'RoundTrip_us',[],'Execution_ns',[], ...
                'Status',uint32([]));
            link.handshake();
        end
        function delete(link)
            if ~isempty(link.Port), flush(link.Port); end
        end
        function information=handshake(link)
            constants=vxHilProtocolConstants();
            frame=link.transact(constants.Message.HELLO,uint32(0),uint8([]));
            if frame.MessageId~=constants.Message.HELLO_ACK || numel(frame.Payload)~=16
                error('AURORA:HILHandshake','Unexpected HELLO response.');
            end
            information.BuildId=typecast(uint8(frame.Payload(1:4)),'uint32');
            information.Capabilities=typecast(uint8(frame.Payload(5:8)),'uint32');
            information.ControlPeriod_us=typecast(uint8(frame.Payload(9:12)),'uint32');
            information.FirmwareVersion=typecast(uint8(frame.Payload(13:16)),'uint32');
        end
        function result=step(link,inputVector,tick)
            constants=vxHilProtocolConstants();
            inputVector=single(inputVector(:));
            if numel(inputVector)~=constants.InputCount
                error('AURORA:HILInput','Expected %d inputs.',constants.InputCount);
            end
            frame=link.transact(constants.Message.SENSOR_VECTOR,uint32(tick), ...
                typecast(inputVector,'uint8'));
            if frame.MessageId~=constants.Message.ACTUATOR_VECTOR || numel(frame.Payload)~=88
                error('AURORA:HILOutput','Unexpected actuator response.');
            end
            result.Output=double(typecast(uint8(frame.Payload(1:72)),'single'));
            result.Execution_ns=typecast(uint8(frame.Payload(73:76)),'uint32');
            result.Status=typecast(uint8(frame.Payload(77:80)),'uint32');
            result.DeadlineMisses=typecast(uint8(frame.Payload(81:84)),'uint32');
            result.Resets=typecast(uint8(frame.Payload(85:88)),'uint32');
            link.Statistics.Execution_ns(end+1)=double(result.Execution_ns);
            link.Statistics.Status(end+1)=result.Status;
        end
        function status=setFault(link,faultId,value)
            constants=vxHilProtocolConstants();
            payload=[typecast(uint16(faultId),'uint8') ...
                typecast(uint16(faultId~=constants.Fault.CLEAR),'uint8') ...
                typecast(uint32(value),'uint8')].';
            status=link.transact(constants.Message.FAULT_COMMAND,uint32(0),payload);
        end
        function resetCount=resetTarget(link)
            constants=vxHilProtocolConstants();
            frame=link.transact(constants.Message.RESET,uint32(0),uint8([]));
            if frame.MessageId~=constants.Message.RESET_ACK
                error('AURORA:HILReset','Target did not acknowledge reset.');
            end
            resetCount=typecast(uint8(frame.Payload(1:4)),'uint32');
        end
        function frame=transact(link,messageId,tick,payload)
            encoded=vxHilEncodeFrame(messageId,link.Sequence,tick,payload,uint8(0));
            start=tic;
            write(link.Port,encoded,'uint8');
            link.Statistics.FramesSent=link.Statistics.FramesSent+1;
            frame=link.receive();
            link.Statistics.RoundTrip_us(end+1)=1e6*toc(start);
            link.Sequence=link.Sequence+1;
        end
        function frame=receive(link)
            deadline=tic;
            while toc(deadline)<link.Timeout_s
                if link.Port.NumBytesAvailable>0
                    bytes=read(link.Port,link.Port.NumBytesAvailable,'uint8');
                    frames=link.Parser.feed(bytes);
                    if ~isempty(frames)
                        frame=frames{1};
                        link.Statistics.FramesReceived=link.Statistics.FramesReceived+1;
                        return;
                    end
                end
                pause(0.001);
            end
            link.Statistics.Timeouts=link.Statistics.Timeouts+1;
            error('AURORA:HILTimeout','No valid response within %.3f s.',link.Timeout_s);
        end
    end
end
