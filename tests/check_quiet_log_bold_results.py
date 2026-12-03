"""Regression: render batch testcase outcomes in one bold, quiet Run Log."""
from pathlib import Path
src=(Path(__file__).resolve().parents[1]/'BusHarnessApp.m').read_text()
assert "appendTestLog('Model status: ' + string(state));" not in src
assert "runResultPanel = uipanel" not in src
assert "runResultGrid = uigridlayout" not in src
assert "runActiveLabel = uilabel(testLogLayout" in src
assert "richRunLog = uihtml(testLogLayout" in src
assert src.index('runTestManagerWithDiagnostics(tc,file)') < src.index('appendTestLog(iterationLabel + ": " + iterationStatus);')
assert "runActiveLabel.Text = 'Testcase Running: Completed';" in src
assert "font-weight:700;color:" in src
assert "renderRunLog();" in src
assert "appendTestLog('Compiled model count: ' + compileCountDescription())" not in src
print('PASS: batch testcase outcomes appear in one bold, quiet Run Log')
