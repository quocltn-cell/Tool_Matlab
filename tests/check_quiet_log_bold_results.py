"""Regression: bold testcase outcome lines in ONE log and live sequential Test Manager execution."""
from pathlib import Path
src=(Path(__file__).resolve().parents[1]/'BusHarnessApp.m').read_text()
assert "appendTestLog('Model status: ' + string(state));" not in src
assert "runResultPanel = uipanel" not in src
assert "runResultGrid = uigridlayout" not in src
assert "runActiveLabel = uilabel(testLogLayout" in src
assert "richRunLog = uihtml(testLogLayout" in src
assert "runActiveLabel.Text = 'Testcase Running: ' + activeScenario;" in src
assert "enableIterations(iterations, iterationNames == activeScenario);" in src
assert src.index("runActiveLabel.Text = 'Testcase Running: ' + activeScenario;") < src.index("caseResultSet = run(tc);") < src.index("appendTestLog(iterationLabel + ': ' + iterationStatus);")
assert "appendTestLog(activeScenario + ': Failed');" in src
assert "runActiveLabel.Text = 'Testcase Running: Completed';" in src
assert "font-weight:700;color:" in src
assert "renderRunLog();" in src
assert "reportResult = reportRuns;" in src
assert "sltest.testmanager.report(reportItems{reportIndex}, reportPath" in src
assert "appendTestLog('Compiled model count: ' + compileCountDescription())" not in src
print('PASS live case result lines, bold single log, status retained, reports')
