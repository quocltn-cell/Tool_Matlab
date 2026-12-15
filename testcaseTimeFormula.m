function [isFormula,factor,clock,operation,limit] = testcaseTimeFormula(raw,type)
% Only parse numeric literals and the two supported clocks, never Excel code.
if nargin < 2, type = "I"; end
text = strtrim(string(raw));
isFormula = false;
factor = [];
clock = "";
operation = "";
limit = [];
if ~isscalar(text) || ismissing(text), return; end
number = '[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?';
ramp = ['(' number ')\s*\*\s*(CurrentTime|EnableTime)'];
if ~isempty(regexpi(char(text),'^=?\s*(min|max)\s*\(','once'))
    pattern = ['^=?\s*(min|max)\s*\(\s*' ramp '\s*,\s*(' number ')\s*\)$'];
    parts = regexpi(char(text),pattern,'tokens','once');
    if ~isempty(parts)
        operation = lower(string(parts{1}));
        limit = str2double(parts{4});
        parts = parts(2:3);
    end
elseif startsWith(text,"=")
    parts = regexpi(char(text),['^=\s*' ramp '$'],'tokens','once');
else
    return
end
if isempty(parts)
    error('BusHarness:InvalidTimeFormula', ...
        'Invalid Type %s Value "%s". Use = 5*CurrentTime, min(5*CurrentTime,3600) or max(-5*EnableTime,-3600).', ...
        char(type),char(text));
end
factor = str2double(parts{1});
if any(~isfinite([factor limit]))
    error('BusHarness:InvalidTimeFormula','Coefficient and limit must be finite: "%s".',char(text));
end
isFormula = true;
clock = string(parts{2});
end
