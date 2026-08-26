function value = vxClamp(value,lowerLimit,upperLimit)
%VXCLAMP Bound values element-by-element.
value = min(max(value,lowerLimit),upperLimit);
end
