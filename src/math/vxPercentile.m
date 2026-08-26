function value = vxPercentile(data,percentage)
%VXPERCENTILE Dependency-free linearly interpolated percentile.
data=sort(data(isfinite(data)));
if isempty(data), value=NaN; return; end
if numel(data)==1, value=data; return; end
index=1+(numel(data)-1)*percentage/100;
lower=floor(index); upper=ceil(index); fraction=index-lower;
value=(1-fraction)*data(lower)+fraction*data(upper);
end
