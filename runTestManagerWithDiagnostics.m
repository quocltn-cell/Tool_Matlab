function [result, failure, diagnostics, partialResults] = runTestManagerWithDiagnostics(tc, testFile)
%RUNTESTMANAGERWITHDIAGNOSTICS Run one batch and retain diagnostics on throw.
diagnostics = strings(0,1);
partialResults = {};
canReadPartial = false;
try
    previous = sltest.testmanager.getResultSets();
    canReadPartial = true;
catch issue
    diagnostics = string(buildFailureLines(issue,'Could not snapshot Test Manager results'));
end

[result, failure, consoleLines] = captureCommandDiagnostics(@() run(tc));
diagnostics = [diagnostics; consoleLines];
if ~isempty(failure) && canReadPartial
    try
        current = sltest.testmanager.getResultSets();
        for k = 1:numel(current)
            if ~isempty(previous) && any(current(k) == previous), continue; end
            cases = getTestCaseResults(current(k));
            for j = 1:numel(cases)
                if strcmpi(cases(j).TestFilePath,testFile) && strcmp(cases(j).Name,tc.Name)
                    partialResults{end+1,1} = cases(j); %#ok<AGROW>
                end
            end
        end
    catch issue
        diagnostics = [diagnostics; string(buildFailureLines(issue,'Could not retrieve partial Test Manager results'))];
    end
end
end
