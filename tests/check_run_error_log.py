"""Verify that a thrown run and a failed batch use diagnostics and the same log writer."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
app = (root / "BusHarnessApp.m").read_text()
runner = (root / "runTestManagerWithDiagnostics.m").read_text()
viewer = (root / "startDiagnosticCapture.m").read_text()
writer = (root / "writeOperationErrorLog.m").read_text()
run = app.split("function runSelectedTests", 1)[1].split("function logResultDiagnostics", 1)[0]
assert run.index("startDiagnosticCapture()") < run.index("testHarnessScenarios")
assert "onCleanup(stopDiagnosticCapture)" in run
assert "rethrow(runFailure)" in run
assert "buildFailureLines(failure, 'Run Test failed')" in run
assert "logResultDiagnostics(details(j), \"Partial iteration " in run
assert run.count("saveRunErrorLog(selected);") == 2
assert "if runHadFailures" in run
assert "writeOperationErrorLog(projectRoot,[logHeader; \"\"; string(logText(:))])" in run
assert "captureCommandDiagnostics(@() run(tc))" in runner
assert "getTestCaseResults(current(k))" in runner and "current(k) == previous" in runner
assert "sldiagviewer.diary(file)" in viewer and "sldiagviewer.diary('off')" in viewer
assert "fullfile(projectRoot,'output')" in writer
assert "'ErrorLog_' char(stamp) '.txt'" in writer and "'UTF-8'" in writer
build = app.split("function processHarness", 1)[1].split("function switchTestMode", 1)[0]
assert build.index("startDiagnosticCapture()") < build.index("readHarnessExcel(excel,")
assert "captureCommandDiagnostics(@generateHarness)" in build
assert "rethrow(buildFailure)" in build
assert "saveHarnessErrorLog(operation,selected);" in build
assert 'saveHarnessErrorLog("Reload Testcase",strings(0,1));' in app
assert 'saveOperationErrorLog(operation,buildLogArea.Value,@appendLog,context,selected);' in app
print("PASS: Run Test keeps exception and diagnostic output and saves failed run logs")
