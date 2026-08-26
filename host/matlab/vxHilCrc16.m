function crc = vxHilCrc16(bytes)
%VXHILCRC16 CRC-16/CCITT-FALSE, polynomial 0x1021, initial 0xFFFF.
bytes=uint8(bytes(:));
crc=uint16(hex2dec('FFFF'));
for index=1:numel(bytes)
    crc=bitxor(crc,bitshift(uint16(bytes(index)),8));
    for bitIndex=1:8
        if bitand(crc,uint16(hex2dec('8000')))~=0
            crc=bitxor(bitshift(crc,1),uint16(hex2dec('1021')));
        else
            crc=bitshift(crc,1);
        end
    end
end
end
