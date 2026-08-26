function product = vxQuaternionMultiply(left,right)
%VXQUATERNIONMULTIPLY Hamilton product for [w;x;y;z].
left = left(:); right = right(:);
lw = left(1); lv = left(2:4);
rw = right(1); rv = right(2:4);
product = [lw*rw-dot(lv,rv);lw*rv+rw*lv+cross(lv,rv)];
end
