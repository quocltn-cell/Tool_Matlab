function test_output_comparison()
% Run from MATLAB with the repository root on the path.
examples = {30, '> 30', '< Parameter', '!= 42', '>Limit'};
modes = uint8([1 2 3 4 2]);
operands = {30, "30", "Parameter", "42", "Limit"};
for k = 1:numel(examples)
    [mode, operand] = testcaseOutputComparison(examples{k});
    assert(isequal(mode,modes(k)));
    assert(isequal(operand,operands{k}));
end
for invalid = [">", "<   ", ">=", "!= = 4"]
    try
        testcaseOutputComparison(invalid);
        error('Test:AcceptedInvalidValue','Accepted an invalid comparison.');
    catch failure
        assert(strcmp(failure.identifier,'BusHarness:OutputComparison'));
    end
end
end
