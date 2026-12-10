function status = integrationOutputStatus(iteration, assessmentPath)
% Aggregate the generated output checks recorded for this iteration.
status = "Unknown";
passed = false;
unreadable = false;
runs = iteration.getVerifyRuns();
for r = 1:numel(runs)
    for k = 1:runs(r).SignalCount
        signal = runs(r).getSignalByIndex(k);
        path = signal.BlockPath;
        if isa(path,'Simulink.SimulationData.BlockPath')
            path = getBlock(path,getLength(path));
        end
        if ~isequal(string(path),string(assessmentPath)), continue; end
        samples = signal.Values.Data(:);
        if any(samples == slTestResult.Fail)
            status = "Failed";
            return
        end
        passed = passed || any(samples == slTestResult.Pass);
        unreadable = unreadable || any(samples ~= slTestResult.Pass & samples ~= slTestResult.Untested);
    end
end
if passed && ~unreadable
    status = "Passed";
end
end
