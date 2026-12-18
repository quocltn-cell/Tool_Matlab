"""Static regression checks for Run Test layout / run status / timer.
Run: python tests/check_run_monitor.py
"""
from pathlib import Path
s = (Path(__file__).resolve().parents[1] / 'BusHarnessApp.m').read_text()
for snippet in (
    "body = uigridlayout(layout,[3 3]",
    "testcases = uipanel(explorer",
    "logSplit.Layout.Column = [1 3]",
    "testLog.Layout.Column = 3",
    "results.Layout.Column = 1",
    "runStatusLabel = uilabel(runMonitorBar",
    "runElapsedLabel = uilabel(runMonitorBar",
    "runCompileLabel = uilabel(runMonitorBar",
    "runMonitorTimer = timer('ExecutionMode','fixedSpacing'",
    "'Period',1,'BusyMode','drop'",
    "function stopRunMonitor()",
    "runTestManagerWithDiagnostics(tc,file)",
    "stopRunMonitor();",
    "get_param(name,'SimulationStatus')",
    "seconds(details(j).Duration)",
    "getTimingInfo(details(j))",
    "function addCompileDiagnostics(messages)",
    "not reported by Test Manager",
    "setRunStatus('Completed with Failures')",
    "setRunStatus('Error')",
    "setRunStatus('Completed')",
):
    assert snippet in s, snippet
assert "logSplitSlider" not in s
assert "splitHeightLabel" not in s
assert "resizeRunLog" not in s
assert "richRunLog = uihtml(testLogLayout" in s
assert "richRunLog.Layout.Row = 3" in s
assert "testcaseRows = uihtml(testcaseGrid" in s
assert "testcaseRows.Layout.Row = 2;" in s
assert "openHarnessForTestcase(rows.TestCase(idx));" in s
assert s.count("stopRunMonitor();") >= 4
assert "'1x', '1x'}, 'ColumnWidth', {'3x', '2x'}" not in s
print('PASS: layout split + status, compile diagnostic, timer and iteration timing')

# Only the explicit menu action can reveal signals, even after a batch run.
assert s.count('dataViewer.select(') == 1
assert 'dataViewer.select(' in s.split('case "view"',1)[1].split('case "report"',1)[0]
assert 'withSignals = activeCase ~= "";' in s and 'signalsPanel.Visible = withSignals;' in s
viewer = (Path(__file__).resolve().parents[1] / 'testDataViewer.m').read_text()
report = viewer.split('function showReport(',1)[1].split('function clearPlots()',1)[0]
assert 'selectScenario(' not in report and 'state.SelectedCase' not in report
assert 'namesForOutput(name,excelName)' in report and 'outputRowColors(reportNames,string(name))' in report
for index, target in enumerate(('body.ColumnWidth','body.RowHeight','logSplit.ColumnWidth','explorer.RowHeight'),1):
    assert f'{target} = paneSizes({index},true)' in s
for prop, saved in [('WindowButtonMotionFcn','motion'), ('WindowButtonUpFcn','up'), ('Pointer','pointer')]:
    assert f'app.{prop} = paneDrag.{saved};' in s

# Filling the last column first can push Build Log into an implicit second row.
log_cells = ["results = uipanel(logSplit", "results.Layout.Row = 1;", "results.Layout.Column = 1;",
             "makeDivider(logSplit,1,2)", "testLog = uipanel(logSplit",
             "testLog.Layout.Row = 1;", "testLog.Layout.Column = 3;"]
positions = [s.index(cell) for cell in log_cells]
assert positions == sorted(positions)
assert "logSplit = uigridlayout(body,[1 3],'RowHeight',{'1x'}" in s
assert "dividers = [workspaceDivider,heightDivider,logDivider,signalDivider]" in s
