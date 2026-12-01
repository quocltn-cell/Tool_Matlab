"""Static checks for HH:MM:SS and stage-based progress footer."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
s = (root/'BusHarnessApp.m').read_text(encoding='utf-8')
fmt = (root/'formatElapsedHMS.m').read_text(encoding='utf-8')
assert "layout = uigridlayout(app, [4 1]);" in s
assert "layout.RowHeight = {66, 0, '1x', 42};" in s
assert "layout.RowHeight = {66, '1x', 0, 42};" in s
assert "progressPanel.Layout.Row = 4;" in s
assert "progressBar = uigauge(progressLayout,'linear'" in s
assert "'Limits',[0 100],'Value',0" in s
for key in ('beginProgress','stepProgress','finishProgress'):
    assert 'function ' + key + '(' in s
for name in ("'Reload Testcase'", "'Run Test'", "'Build Test'", "'Gen Report'"):
    assert name in s
assert "beginProgress(operation,'Validating project and testcase selection')" in s
assert "stepProgress(40,'Running Test Manager (duration not measurable by API)')" in s
assert "stepProgress(75,'Test Manager finished; processing results')" in s
assert "finishProgress(false,'Run Test failed')" in s
assert "finishProgress(true,'Run Test finished')" in s
assert "finishProgress(false,'Report export failed')" in s
assert "finishProgress(false,'Cancelled — existing Test Manager file unchanged')" in s
assert "runElapsedLabel.Text = 'Elapsed: 00:00:00'" in s
assert "formatElapsedHMS(toc(runMonitorStarted))" in s
assert "sprintf('Elapsed: %.0f s'" not in s
assert "whole = floor(double(secondsElapsed));" in fmt
assert "text = sprintf('%02d:%02d:%02d',hours,minutes,secondsPart);" in fmt
assert "settingCancelButton = uibutton(actions, 'Text', 'Cancel'" in s
assert "runCancelButton = uibutton(testActions, 'Text', 'Cancel'" in s
assert "formatElapsedHMS(toc(buildClock))" in s
assert "onCleanup(@stopBuildClock)" in s
assert "error('BusHarnessApp:Cancelled','Operation cancelled.')" in s
assert "checkCancel();\n            setCancellable(false);\n            stage = 'replacing" in s
assert "checkCancel();\n                setCancellable(false);\n                if ~isfile(tempReport)" in s
print('PASS: footer, stage progress, errors/cancel and HH:MM:SS formatting')
