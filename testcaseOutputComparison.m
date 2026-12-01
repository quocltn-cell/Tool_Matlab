function [mode, operand] = testcaseOutputComparison(raw)
% Parse a Type O value. Plain values retain equality (mode 1).
mode = uint8(1);
operand = raw;
if ~(ischar(raw) || (isstring(raw) && isscalar(raw)))
    return
end
text = strtrim(string(raw));
prefixes = [">", "<", "!="];
if ~startsWith(text, prefixes), return; end
prefix = extractBefore(text, 2);
if startsWith(text,"!="), prefix = "!="; end
mode = uint8(find(prefixes == prefix, 1) + 1);
operand = strtrim(extractAfter(text, strlength(prefix)));
if strlength(operand) == 0 || startsWith(operand, [">", "<", "=", "!"])
    error('BusHarness:OutputComparison', ...
        'Use >, < or != followed by a value or a parameter name.');
end
end
