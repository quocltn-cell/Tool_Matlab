"""Guard unified Run Test settings and per-signal verification windows."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
app = (root / 'BusHarnessApp.m').read_text()
harness = (root / 'createBusTestHarness.m').read_text()
viewer = (root / 'testDataViewer.m').read_text()

assert 'integrationTestTab' not in app and 'testModes' not in app
assert "'Off','Checkpoint only','Whole time group'" in app
assert 'tc = getTestCaseByName(suite, model);' in app
assert app.count('addScenarioTestCase(suite,') == 2  # one call and one definition
assert 'configureVerification(harness,integrationVerify.Value)' in app
assert 'BusHarnessCheckpointV1' in app and 'BusHarnessCheckpointV1' in harness
assert 'levels == 2' in app
assert "output verification start %.15g ms is off the sample grid" in app
assert "'Value','0'" in harness
assert 'integrationMode + " == 0 || " + eventSymbols(k) + " >= " + integrationMode' in harness
assert 'scenario = addElement(scenario, track, char(eventNames(j)));' in harness
assert 'verificationWindow(windowTimes,[rows.Time],fixedStep)' in harness
assert 'testcase.TimePoints(:)' in harness
assert 'duration + fixedStep/2' in harness
assert 'track.IsEventTime' in harness
assert 'mode(~(enabled >= pair.Integration)) = 0;' in viewer
assert 'cases(current).TimePoints(end+1,1) = elapsed / 1000;' in (root / 'readHarnessExcel.m').read_text()
assert 'shadeVerification(ax,s,fullY)' in viewer
assert 'state.Integration = double(integration)' in viewer
assert harness.count('floorUnsignedValue(formulaValue,sample)') == 2
assert 'value = floorUnsignedValue(value,sample)' in harness
print('PASS: one run panel, per-signal checkpoints and groups, uint flooring')
