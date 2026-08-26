function quaternion = vxQuaternionNormalise(quaternion)
%VXQUATERNIONNORMALISE Normalise Hamilton quaternion [w;x;y;z].
quaternion = quaternion(:);
magnitude = norm(quaternion);
if magnitude < 1e-12 || any(~isfinite(quaternion))
    quaternion = [1;0;0;0];
else
    quaternion = quaternion/magnitude;
end
if quaternion(1) < 0
    quaternion = -quaternion;
end
end
