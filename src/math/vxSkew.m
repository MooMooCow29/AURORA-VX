function matrix = vxSkew(vector)
%VXSKEW Return the cross-product matrix for a 3-vector.
vector = vector(:);
matrix = [0,-vector(3),vector(2);vector(3),0,-vector(1);-vector(2),vector(1),0];
end
