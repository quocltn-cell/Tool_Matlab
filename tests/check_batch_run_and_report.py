"""Ensure one Test Manager run for all selected iterations and one report."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
s = (root / 'BusHarnessApp.m').read_text()
run = s.split('function runSelectedTests(~, ~)',1)[1].split('function renderRunLog()',1)[0]
report = s.split('function generateReport(~, ~)',1)[1].split('function iterationOutcomeText(',1)[0]
runner = (root / 'runTestManagerWithDiagnostics.m').read_text()
assert run.count('runTestManagerWithDiagnostics(tc,file)') == 1
assert runner.count('captureCommandDiagnostics(@() run(tc))') == 1
capture = (root / 'captureCommandDiagnostics.m').read_text()
assert "evalc('executeAction(action)')" in capture
assert 'catch failure' in capture
assert 'enableIterations(iterations, ismember(iterationNames, selected));' in run
assert "runActiveLabel.Text = 'Testcase Running: All selected';" in run
assert "runActiveLabel.Text = 'Testcase Running: Completed';" in run
assert 'appendTestLog(iterationLabel + ": " + iterationStatus);' in run
assert 'run(tc);' not in run
assert 'reportRuns' not in run
assert 'reportResult = latestReportResult;' in run
assert report.count('sltest.testmanager.report(reportResult, tempReport') == 1
assert "movefile(tempReport, filePath, 'f')" in report
assert 'reportItems' not in report and 'targetPaths' not in report
assert 'richRunLog.HTMLSource' in s
print('PASS: batch run with one combined report, rich log retained')

tree = s.split('function handleTreeAction',1)[1].split('function updateScenarios',1)[0]
assert 'if busy && ~(runningCases && inspect)' in tree
assert tree.index('if ~inspect') < tree.index('request.checked') < tree.index('case "view"')
assert 'pendingReport = rows.TestCase(idx);' in tree
assert 'onCleanup(@finishCaseRun)' in run
finish = run.split('function finishCaseRun()',1)[1].split('function saveRunErrorLog',1)[0]
assert finish.index('runningCases = false') < finish.index('setBusy(false)') < finish.index('dataViewer.report(')
assert run.index('clearSignalView();') < run.index('setBusy(true);')
