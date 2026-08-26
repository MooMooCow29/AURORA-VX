function quaternion = vxSmallAngleQuaternion(deltaAngle)
%VXSMALLANGLEQUATERNION Convert a small rotation vector to quaternion.
deltaAngle=deltaAngle(:); angle=norm(deltaAngle);
if angle<1e-8
    quaternion=vxQuaternionNormalise([1;0.5*deltaAngle]);
else
    axis=deltaAngle/angle;
    quaternion=[cos(angle/2);axis*sin(angle/2)];
end
end
