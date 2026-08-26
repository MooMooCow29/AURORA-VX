function code = vxMissionModeCode(mode)
%VXMISSIONMODECODE Map mission string to embedded avionics interface code.
switch string(mode)
    case "TAKEOFF", code=1;
    case "MISSION", code=2;
    case "DEGRADED_NAV", code=3;
    case "DIVERT", code=4;
    case "LANDING", code=5;
    case "CONTROLLED_LANDING", code=6;
    otherwise, code=2;
end
end
