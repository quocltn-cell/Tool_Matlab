"""Guard the two run modes and the single-sample Integration Test pipeline."""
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
assert "output checkpoint %.15g ms is off the sample grid" in app
assert "'Value','0'" in harness
assert 'integrationMode + " == 0 || abs(t - "' in harness
assert 'scenario = addElement(scenario, track, char(eventNames(j)));' in harness
assert 'data(time >= rows(k).Time) = rows(k).Time;' in harness
assert 'track.IsEventTime' in harness
assert 'checkTimes = pair.Checkpoints;' in viewer and "lineStyle = 'none';" in viewer
print('PASS: Integration Test uses per-signal checkpoints and Unit Test keeps held expectations')
