"""Regression: quiet status transitions, bold testcase pass/fail UI."""
from pathlib import Path
src = (Path(__file__).resolve().parents[1] / 'BusHarnessApp.m').read_text()
assert "appendTestLog('Model status: ' + string(state));" not in src
assert "runMonitorLastState = state;" in src
assert "setRunStatus('Compiled (Fast Restart)');" in src
assert "case {'running','restarting','paused','stopping'}" in src
assert "appendTestLog('Compile state observed: ' + string(name));" in src
assert "runResultGrid = uigridlayout(runResultPanel,[1 2]" in src
assert "'Scrollable','on'" in src
assert "testMessages.Layout.Row = 3;" in src
assert "addRunResultRow(iterationLabel,iterationStatus);" in src
assert "resetRunResultRows();" in src
assert "'FontWeight','bold','Tooltip',char(testcaseName)" in src
assert "'FontWeight','bold','HorizontalAlignment','right'" in src
assert 'case "passed"' in src and 'case "failed"' in src
assert "appendTestLog('Compiled model count: ' + compileCountDescription())" not in src
assert "appendTestLog('Hierarchy contains '" not in src
assert (Path(__file__).resolve().parents[1] / 'VERSION').read_text().strip() == '1.5.2'
print('PASS: log remains quiet and bold PASS/FAIL result cards appear per testcase')
