function time = testcaseFormulaTimeline(baseTime, updates, fixedStep)
%TESTCASEFORMULATIMELINE Add fixed-step samples only for dynamic input or expected output values.
% Keeps all original event times (seconds) including non-grid steps.
time = unique(double(baseTime(:)));
if isempty(time)
    time = [0; 1];
end
hasFormula = false;
for k = 1:numel(updates)
    try
        formula = testcaseTimeFormula(updates(k).Value,updates(k).Type);
    catch failure
        throw(addCause(MException('BusHarness:InvalidTimeFormula', ...
            'Excel row %d: %s',updates(k).Row,failure.message),failure));
    end
    hasFormula = hasFormula || formula;
end
if ~hasFormula
    return
end
if ~isscalar(fixedStep) || ~isnumeric(fixedStep) || ...
        ~isfinite(fixedStep) || fixedStep <= 0
    error('BusHarness:TimeFormulaSampleTime', ...
        'Cannot determine a positive numeric harness fixed step for Value formulas.');
end
endTime = max(time);
count = floor(endTime / fixedStep + 1e-10);
if count > 250000
    error('BusHarness:TimeFormulaSamples', ...
        ['Formula needs more than 250000 timeline samples. ' ...
         'Reduce testcase duration or choose a larger model fixed step.']);
end
grid = (0:count)' * fixedStep;
time = unique([time; grid]);
end
