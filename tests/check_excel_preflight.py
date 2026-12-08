"""Ensure invalid Excel cannot replace an existing generated harness or merge."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
app = (root / 'BusHarnessApp.m').read_text()
generator = (root / 'createBusTestHarness.m').read_text()
process = app.split('function processHarness(', 1)[1].split('function switchTestMode', 1)[0]
replacement = app.split('function info = buildSingleHarness(', 1)[1].split('function [harness, model', 1)[0]
prepare = replacement.split('function prepareReplacement()', 1)[1]

assert process.index('[allCases, merged] = readHarnessExcel') < process.index('if total == 0')
assert process.index('selectedCases = allCases') < process.index('generatedInfo = buildSingleHarness')
assert generator.index('cases = readHarnessExcel') < generator.index('load_system(char(model))')
assert generator.index('buildExcelScenarios(cases, inputs') < generator.index('beforeBuild();')
assert generator.index('beforeBuild();') < generator.index('new_system(harness')
read_slope = generator.index("useDivisionForNetSlope = get_param(model, 'UseDivisionForNetSlopeComputation')")
write_slope = generator.index("set_param(harness, 'UseDivisionForNetSlopeComputation', useDivisionForNetSlope)")
assert read_slope < generator.index('beforeBuild();')
assert generator.index('new_system(harness') < write_slope < generator.index("set_param(harness, 'SimulationCommand', 'update')")
assert generator.index('beforeBuild();') < generator.index("save(matFile, '-struct', 'scenarioData')")
assert 'checkCancel, selectedCases, @prepareReplacement' in replacement
assert 'publishMergedWorkbook();' in prepare and 'close_system(char(oldName),0)' in prepare
assert 'movefile(mergedBackup, mergedFile' in process
print('PASS: Excel structure and selected signal data checked before build and replacement; fixed-point settings copied before update')
