function [position,velocity,acceleration,quaternion,bodyRate] = ...
    vxESKFQualificationTruth(time)
%VXESKFQUALIFICATIONTRUTH Smooth analytic 3-D qualification trajectory.

position=[1.8*time+15*sin(0.045*time);18*sin(0.035*time);45+6*sin(0.07*time)];
velocity=[1.8+0.675*cos(0.045*time);0.63*cos(0.035*time);0.42*cos(0.07*time)];
acceleration=[-0.030375*sin(0.045*time);-0.02205*sin(0.035*time);-0.0294*sin(0.07*time)];

eulerAngles=[deg2rad(4)*sin(0.18*time);deg2rad(3)*sin(0.15*time); ...
    0.018*time+0.15*sin(0.05*time)];
eulerRates=[deg2rad(4)*0.18*cos(0.18*time); ...
    deg2rad(3)*0.15*cos(0.15*time);0.018+0.0075*cos(0.05*time)];
quaternion=vxEulerToQuaternion(eulerAngles);
phi=eulerAngles(1); theta=eulerAngles(2);
bodyRate=[1,0,-sin(theta);0,cos(phi),sin(phi)*cos(theta); ...
    0,-sin(phi),cos(phi)*cos(theta)]*eulerRates;
end
