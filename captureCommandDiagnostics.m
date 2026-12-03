function [result, failure, lines] = captureCommandDiagnostics(action)
%CAPTURECOMMANDDIAGNOSTICS Keep Command Window text even if the action throws.
[console, result, failure] = evalc('executeAction(action)');
lines = strings(0,1);
if strlength(strtrim(string(console))) > 0
    lines = ["MATLAB Command Window"; reshape(splitlines(string(console)),[],1)];
end
end

function [result, failure] = executeAction(action)
result = [];
failure = [];
try
    result = action();
catch failure
    % Return the original MException, including its complete cause tree.
end
end
