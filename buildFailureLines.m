function lines = buildFailureLines(failure, label)
%BUILDFAILURELINES Format a MATLAB exception without dropping nested causes.
heading = string(label);
if ~isempty(failure.identifier)
    heading = heading + " [" + string(failure.identifier) + "]";
end
% Keep a column for both one-line and multiline exceptions.
lines = reshape(splitlines(string(failure.message)), [], 1);
lines(1) = heading + ": " + lines(1);
for frame = reshape(failure.stack, 1, [])
    lines(end+1,1) = sprintf('  %s:%d (%s)', frame.name, frame.line, frame.file); %#ok<AGROW>
end
for k = 1:numel(failure.cause)
    details = buildFailureLines(failure.cause{k}, sprintf('Cause %d', k));
    lines = [lines; "  " + string(details(:))]; %#ok<AGROW>
end
lines = cellstr(lines);
end
