function tests = test_output_time_origin
tests = functiontests(localfunctions);
end

function testDelayedFirstSample(testCase)
signal = timetable(seconds([0.01;0.02]),[1;0],'VariableNames',{'Status'});
recorded = flattenTestSignals(signal,"Bus");
verifyEqual(testCase,recorded.Time,[0.01;0.02]);
verifyEqual(testCase,recorded.Data,[1;0]);
end
