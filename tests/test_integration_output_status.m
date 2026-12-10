function tests = test_integration_output_status
tests = functiontests(localfunctions);
end

function testIterationVerdicts(testCase)
path = 'Harness/Test Assessment';
makeSignal = @(block,data) struct('BlockPath',block,'Values',struct('Data',data));
scoped = makeSignal(path,[slTestResult.Untested slTestResult.Pass]);
foreign = makeSignal('Referenced/Test Assessment',slTestResult.Fail);
signals = [foreign scoped];
% Struct function handles are called through fields in this fixture.
verifyEqual(testCase, reduceSignals(signals,path), "Passed");
signals(2).Values.Data = [slTestResult.Fail slTestResult.Pass];
verifyEqual(testCase, reduceSignals(signals,path), "Failed");
signals(2).Values.Data = slTestResult.Untested;
verifyEqual(testCase, reduceSignals(signals,path), "Unknown");
end

function result = reduceSignals(signals,path)
run.SignalCount = numel(signals);
run.getSignalByIndex = @(index) signals(index);
iteration.getVerifyRuns = @() run;
result = integrationOutputStatus(iteration,path);
end
