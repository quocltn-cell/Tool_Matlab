function test_time_formula()
%TEST_TIME_FORMULA Run in MATLAB from repository root:
%  addpath('tests'); test_time_formula
[tf,k,clock] = testcaseTimeFormula('= 0.4*CurrentTime');
assert(tf && abs(k-0.4)<eps && strcmpi(clock,'CurrentTime'));
[tf,k,clock] = testcaseTimeFormula(' = -2.5e-1 * EnableTime ');
assert(tf && abs(k+0.25)<eps && strcmpi(clock,'EnableTime'));
[tf,~,~] = testcaseTimeFormula('MotorSpeedParam');
assert(~tf);
[tf,~,~] = testcaseTimeFormula(25);
assert(~tf);
updates = struct('Value', '= 0.4*CurrentTime', 'Type', "I", 'Row', 5);
time = testcaseFormulaTimeline([0;0.025;0.05;0.1],updates,0.01);
assert(any(abs(time-0.025)<1e-12));
assert(any(abs(time-0.07)<1e-12));
assert(abs(0.4*time(end)-0.04)<1e-12);
updates.Value = '= 0.4*EnableTime';
time = testcaseFormulaTimeline([0;0.025;0.05],updates,0.01);
enableValue = 0.4*(time(time>=0.025)-0.025);
assert(abs(enableValue(1))<1e-12);
assert(abs(enableValue(end)-0.01)<1e-12);
caught = false;
try
    testcaseTimeFormula('= sin(CurrentTime)');
catch err
    caught = strcmp(err.identifier,'BusHarness:InvalidTimeFormula');
end
assert(caught,'Unsupported formulas must be rejected.');
for kind = ["I","O"]
    updates = struct('Value',"",'Type',kind,'Row',5,'Time',10);
    for clock = ["CurrentTime","EnableTime"]
        t = [10;11;12];
        expected = 5*t;
        if clock == "EnableTime", expected = expected - 50; end
        updates.Value = "= 5*" + clock;
        [dynamic,~,y] = testcaseFormulaSamples(updates,1,t,0);
        assert(dynamic && isequal(y,expected));
        bound = expected(2);
        updates.Value = "min(5*" + clock + "," + string(bound) + ")";
        [~,~,y] = testcaseFormulaSamples(updates,1,t,0);
        assert(isequal(y,[expected(1);bound;bound]));
        updates.Value = "max(-5*" + clock + "," + string(-bound) + ")";
        [~,~,y] = testcaseFormulaSamples(updates,1,t,0);
        assert(isequal(y,[-expected(1);-bound;-bound]));
    end
    updates.Time = 0;
    updates.Value = 'min(5*CurrentTime,3600)';
    time = testcaseFormulaTimeline([0;721],updates,1);
    [dynamic,mask,y] = testcaseFormulaSamples(updates,1,time,single(0));
    assert(dynamic && all(mask) && isequal(y(end-2:end),[3595;3600;3600]));
    updates.Time = 10;
    updates.Value = ' = MAX( -5 * EnableTime, -3.6e3 ) ';
    [~,mask,y] = testcaseFormulaSamples(updates,1,[9;10;729;730;731],0);
    assert(~mask(1) && isequal(y,[0;-3595;-3600;-3600]));
    updates.Value = 'min(5*CurrentTime,3600)';
    updates(2) = updates(1);
    updates(2).Value = 2;
    updates(2).Time = 11;
    [~,mask,y] = testcaseFormulaSamples(updates,1,[9;10;11;12],0);
    assert(isequal(find(mask),2) && y == 50);
    for bad = ["min(5*CurrentTime,)", "max(5*CurrentTime,1e999)", "min(eval(x),4)", "= 2*UnknownTime"]
        updates(1).Value = bad;
        caught = false;
        try
            testcaseFormulaTimeline([0;12],updates,0.01);
        catch err
            caught = strcmp(err.identifier,'BusHarness:InvalidTimeFormula') && contains(err.message,'row 5');
        end
        assert(caught);
    end
end
fprintf('PASS: input and output time formulas with and without bounds\n');
end
