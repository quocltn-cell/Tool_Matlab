function value = floorUnsignedValue(value,sample)
% Preserve the original precision until range validation and final cast.
if isinteger(sample) && startsWith(class(sample),'uint') && isfloat(value) && isreal(value)
    value = floor(value);
end
end
