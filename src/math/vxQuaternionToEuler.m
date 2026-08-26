function eulerAngles = vxQuaternionToEuler(quaternion)
%VXQUATERNIONTOEULER Convert quaternion to 3-2-1 roll/pitch/yaw.
rotation=vxQuaternionToDCM(quaternion);
theta=asin(vxClamp(-rotation(3,1),-1,1));
phi=atan2(rotation(3,2),rotation(3,3));
psi=atan2(rotation(2,1),rotation(1,1));
eulerAngles=[phi;theta;psi];
end
