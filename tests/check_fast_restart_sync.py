"""Static smoke test for Fast Restart synchronization in the Unit Test app."""
from pathlib import Path
s = (Path(__file__).resolve().parents[1] / "BusHarnessApp.m").read_text(encoding="utf-8")
assert "'ValueChangedFcn', @onFastRestartChanged" in s
assert "function onFastRestartChanged(~, ~)" in s
assert "setHarnessFastRestart(harnessFile, requested)" in s
assert "applyFastRestartToTestManager(requested, modelName)" in s
assert "setProperty(tcSync, 'FastRestart', logical(enabled))" in s
assert "saveToFile(tfSync)" in s
assert "set_param(name, 'FastRestart', requested)" in s
assert "applyRunSettings(tf, tc, harness);" in s
assert "setHarnessFastRestart(savedHarnessFile(), logical(fastRestart.Value))" in s
assert s.index("configureOutputLoggingForTest(tc,harness)") < s.index("applyRunSettings(tf, tc, harness);")
assert 'toolVersion = simulinkTestingVersion();' in (Path(__file__).resolve().parents[1] / "createBusTestHarness.m").read_text(encoding="utf-8")
print("PASS: Fast Restart checkbox and Run Test synchronize harness and Test Manager")

build = s.split("function info = buildSingleHarness(",1)[1].split("function disabled = prepareHarnessForBuild(",1)[0]
guard = s.split("function disabled = prepareHarnessForBuild(",1)[1].split("function [harness, model, active, scenarios]",1)[0]
assert build.index("prepareHarnessForBuild(char(oldModels(k)),inputFolder)") < build.index("createBusTestHarness(")
assert build.index("prepareHarnessForBuild(char(oldName),inputFolder)") < build.index("close_system(char(oldName),0)")
off = guard.index("set_param(name,'FastRestart','off')")
assert guard.index("fileparts(file)") < guard.index("{'stopped','initialized','compiled'}") < off
assert off < guard.rindex("get_param(name,'SimulationStatus')") < guard.index("BusHarness:UnsavedHarness")
assert "SimulationCommand" not in guard and "fastRestart.Value =" not in build + guard

watch = s.split('function observeFastRestart(baselineOnly)',1)[1].split('function onFastRestartChanged',1)[0]
assert "if busy ||" in watch
assert "get_param(name,'FileName'),file" in watch
assert watch.index('~bdIsLoaded(name)') < watch.index("get_param(name,'FastRestart')")
assert "changed = enabled ~= restartState;" in watch
assert "if ~baselineOnly && changed" in watch and "fastRestart.Value = enabled;" in watch
for command in ('load_system(', 'set_param(', 'setProperty(', 'saveSelection('):
    assert command not in watch
transition = s.split("function setBusy(value)",1)[1].split("function file = savedHarnessFile()",1)[0]
assert transition.index('observeFastRestart(false)') < transition.index('busy = value;') < transition.index('observeFastRestart(true)')
assert "observeFastRestart(false);" in s.split('function showSettings',1)[1].split('function hideSettings',1)[0]
assert "observeFastRestart(false);" in s.split('function [ok, saveFailure] = saveSelection',1)[1].split('data.TestSettings =',1)[0]
assert "app.DeleteFcn = @deleteWorkspace;" in s and "delete(restartTimer);" in s
