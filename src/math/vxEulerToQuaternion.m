function quaternion = vxEulerToQuaternion(eulerAngles)
%VXEULERTOQUATERNION Convert 3-2-1 roll/pitch/yaw.
phi=eulerAngles(1)/2; theta=eulerAngles(2)/2; psi=eulerAngles(3)/2;
cr=cos(phi); sr=sin(phi); cp=cos(theta); sp=sin(theta); cy=cos(psi); sy=sin(psi);
quaternion=[cr*cp*cy+sr*sp*sy;sr*cp*cy-cr*sp*sy;cr*sp*cy+sr*cp*sy;cr*cp*sy-sr*sp*cy];
quaternion=vxQuaternionNormalise(quaternion);
end
