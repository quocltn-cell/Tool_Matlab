"""Guard the two run modes and the interval-based Integration Test pipeline."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
app = (root / 'BusHarnessApp.m').read_text()
harness = (root / 'createBusTestHarness.m').read_text()
viewer = (root / 'testDataViewer.m').read_text()

assert "'Title','Unit Test'" in app and "'Title','Integration Test'" in app
assert "addScenarioTestCase(suite, model, harness, active, scenarios, false" in app
assert "tc = getTestCaseByName(suite, [model ' Integration Test']);" in app
assert "addParameterOverride(parameters,'Value',1,'BlockPath',[harness '/Verification Mode'])" in app
assert "setTestParam(iteration, 'ParameterSet', 'Integration Test')" in app
assert "output verification start %.15g ms is off the sample grid" in app
assert "'Value','0'" in harness
assert 'integrationMode + " == 0 || " + eventSymbols(k) + " > 0"' in harness
assert 'scenario = addElement(scenario, track, char(eventNames(j)));' in harness
assert 'data = double(ismember(time, [rows.Time]));' in harness
assert 'testcase.TimePoints(:)' in harness
assert 'duration + fixedStep/2' in harness
assert 'track.IsEventTime' in harness
assert 'mode(~(enabled > 0)) = 0;' in viewer
assert 'cases(current).TimePoints(end+1,1) = elapsed / 1000;' in (root / 'readHarnessExcel.m').read_text()
print('PASS: Integration Test uses per-signal intervals and Unit Test keeps held expectations')
