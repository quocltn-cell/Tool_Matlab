"""Static regression checks for per-case Open Harness and scenario selection."""
from pathlib import Path
s=(Path(__file__).resolve().parents[1]/'BusHarnessApp.m').read_text()
assert "testcaseRows = uihtml(testcaseGrid" in s
assert "'DataChangedFcn',@handleTreeAction" in s
assert 'openHarnessForTestcase(rows.TestCase(idx));' in s
assert "rows.Selected = ismember((1:height(rows))',request.checked(:));" in s
assert 'testcaseList.Data = rows;' in s
assert 'scenarioNames = harnessScenarioNames(rows.TestCase);' in s
assert 'scenario = scenarioNames(match);' in s
assert 'if ~ismember(scenario,scenarios)' in s
assert "set_param(editor,'ActiveScenario',char(scenario));" in s
assert 'open_system(char(harness));' in s
assert 'open_system(editor);' in s
assert 'if ~ismember(lower(simState),["stopped","initialized","compiled"])' in s
assert s.count('renderRunTestcaseRows();') >= 6
print('PASS: tree action, correct MAT scenario mapping, checkbox preservation, Fast Restart guard')
