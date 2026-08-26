function angle = vxWrapToPi(angle)
%VXWRAPTOPI Wrap radians to [-pi,pi].
angle = atan2(sin(angle),cos(angle));
end
