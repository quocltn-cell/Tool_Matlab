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
if type == "O"
    if ~startsWith(text,"=") && isempty(regexpi(char(text),'^(min|max)\s*\(','once'))
        return
    end
    pattern = ['^=?\s*(min|max)\s*\(\s*' ramp '\s*,\s*(' number ')\s*\)$'];
    parts = regexpi(char(text),pattern,'tokens','once');
    if isempty(parts)
        error('BusHarness:InvalidTimeFormula', ...
            'Invalid output Value "%s". Use min(5*CurrentTime,3600) or max(-5*EnableTime,-3600).',char(text));
    end
    operation = lower(string(parts{1}));
    limit = str2double(parts{4});
    parts = parts(2:3);
else
    if ~startsWith(text,"="), return; end
    parts = regexpi(char(text),['^=\s*' ramp '$'],'tokens','once');
    if isempty(parts)
        error('BusHarness:InvalidTimeFormula', ...
            'Unsupported Value formula "%s". Use = 0.4*CurrentTime or = 0.4*EnableTime.',char(text));
    end
end
factor = str2double(parts{1});
if any(~isfinite([factor limit]))
    error('BusHarness:InvalidTimeFormula','Coefficient and limit must be finite: "%s".',char(text));
end
isFormula = true;
clock = string(parts{2});
end
