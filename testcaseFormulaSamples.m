function [dynamic,indices,values] = testcaseFormulaSamples(rows,k,time,sample)
% Rows are ordered updates for one signal. The next assignment owns its timestamp.
row = rows(k);
[dynamic,factor,clock,operation,limit] = testcaseTimeFormula(row.Value,row.Type);
indices = [];
values = [];
if ~dynamic, return; end
if ~isscalar(sample) || ~(isnumeric(sample) || islogical(sample)) || isenum(sample)
    error('BusHarness:TimeFormulaType','Time formulas require a scalar numeric signal.');
end
indices = time >= row.Time;
if k < numel(rows)
    indices = indices & time < rows(k+1).Time;
end
t = time(indices);
if strcmpi(clock,'EnableTime'), t = t - row.Time; end
values = factor * t;
if operation == "min"
    values = min(values,limit);
elseif operation == "max"
    values = max(values,limit);
end
end
