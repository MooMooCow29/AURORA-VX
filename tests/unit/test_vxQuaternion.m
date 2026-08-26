function tests=test_vxQuaternion
tests=functiontests(localfunctions);
end
function identityRotation(testCase)
q=vxEulerToQuaternion([0;0;0]);
verifyEqual(testCase,q,[1;0;0;0],'AbsTol',1e-12);
verifyEqual(testCase,vxQuaternionToDCM(q),eye(3),'AbsTol',1e-12);
end
function roundTripEuler(testCase)
angles=deg2rad([12;-8;47]);
verifyEqual(testCase,vxQuaternionToEuler(vxEulerToQuaternion(angles)),angles,'AbsTol',1e-10);
end
function integrationMaintainsNorm(testCase)
q=[1;0;0;0];
for index=1:5000, q=vxQuaternionIntegrate(q,deg2rad([15;7;-11]),0.002); end
verifyEqual(testCase,norm(q),1,'AbsTol',1e-12);
end
