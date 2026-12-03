function test_build_failure_lines()
%TEST_BUILD_FAILURE_LINES Run in MATLAB with the repo and tests on the path.
try
    throwNestedFailure();
catch failure
    lines = string(buildFailureLines(failure,'Build failed'));
    assert(iscolumn(lines));
    assert(lines(1) == "Build failed [BusHarnessTest:Build]: Build could not finish.");
    assert(lines(2) == "Check the workbook.");
    assert(any(contains(lines,"test_build_failure_lines.m")));
    assert(any(contains(lines,"Cause 1 [BusHarnessTest:Import]")));
    assert(any(contains(lines,"Cause 1 [BusHarnessTest:Cell]")));
    assert(any(contains(lines,"Cause 2 [BusHarnessTest:Cleanup]")));
    return
end
error('BusHarnessTest:MissingFailure','Expected the test exception.');
end

function throwNestedFailure()
try
    error('BusHarnessTest:Cell','Invalid value at row 30.');
catch inner
    importError = addCause(MException('BusHarnessTest:Import','Sheet 2.'),inner);
    buildError = MException('BusHarnessTest:Build','%s',sprintf('Build could not finish.\nCheck the workbook.'));
    buildError = addCause(buildError,importError);
    buildError = addCause(buildError,MException('BusHarnessTest:Cleanup','Backup remains.'));
    throw(buildError);
end
end
