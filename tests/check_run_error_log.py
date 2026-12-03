"""Verify that a thrown run and a failed batch use diagnostics and the same log writer."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
app = (root / "BusHarnessApp.m").read_text()
runner = (root / "runTestManagerWithDiagnostics.m").read_text()
viewer = (root / "startRunDiagnosticCapture.m").read_text()
writer = (root / "writeRunErrorLog.m").read_text()
run = app.split("function runSelectedTests", 1)[1].split("function logResultDiagnostics", 1)[0]
assert run.index("startRunDiagnosticCapture()") < run.index("testHarnessScenarios")
assert "onCleanup(stopDiagnosticCapture)" in run
assert "rethrow(runFailure)" in run
assert "buildFailureLines(failure, 'Run Test failed')" in run
assert "logResultDiagnostics(details(j), \"Partial iteration " in run
assert run.count("saveRunErrorLog(selected);") == 2
assert "if runHadFailures" in run
assert "writeRunErrorLog(projectRoot,[logHeader; \"\"; string(testMessages.Value(:))])" in run
assert "catch failure" in runner.split("function [result, failure] = executeRun", 1)[1]
assert "getTestCaseResults(current(k))" in runner and "current(k) == previous" in runner
assert "sldiagviewer.diary(file)" in viewer and "sldiagviewer.diary('off')" in viewer
assert "fullfile(projectRoot,'output')" in writer
assert "Run_Test_Error_" in writer and "'UTF-8'" in writer
print("PASS: Run Test keeps exception and diagnostic output and saves failed run logs")
