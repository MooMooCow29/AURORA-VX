function quaternionNext = vxQuaternionIntegrate(quaternion,bodyRate,dt)
%VXQUATERNIONINTEGRATE First-order quaternion propagation.
omegaQuaternion = [0;bodyRate(:)];
quaternionDerivative = 0.5*vxQuaternionMultiply(quaternion,omegaQuaternion);
quaternionNext = vxQuaternionNormalise(quaternion+quaternionDerivative*dt);
end
