"""Static smoke checks for automatic MAT refresh and structural rebuild."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]
src=(root / "BusHarnessApp.m").read_text(encoding="utf-8")
helper=(root / "createBusTestHarness.m").read_text(encoding="utf-8")
assert "'Text', 'Update Testcases'" in src
assert "'Text', 'Load Testcase to Harness'" in src
preview=src.split("    function reloadExcelPreview(~, ~)",1)[1].split("    function loadTestcaseToHarness(~, ~)",1)[0]
assert "readTestcaseNames()" in preview
assert "processHarness(true, true);" in preview
assert 'if harnessFile == "" || ~isfile(harnessFile)' in preview
assert "save_system(" not in preview
structural=src.split("    function loadTestcaseToHarness(~, ~)",1)[1].split("    function toggleAllCases()",1)[0]
assert "uiconfirm(app" in structural
assert "processHarness(false, true);" in structural
load=src.split("    function processHarness(reload, updateAll)",1)[1].split("    function buildTest(~, ~)",1)[0]
assert "currentMatNames = importedScenarioNames()" in load
assert "selected = excelNames(ismember(availableNames,currentMatNames))" in load
assert 'generatedInfo = createBusTestHarness(model, "", mergedPaths, outputFolder, "", existingHarness, @checkCancel)' in load
assert "generatedInfo = buildSingleHarness(model, mergedPaths, outputFolder, @checkCancel, ..." in load
assert "MAT scenarios updated:" in load
assert "dataViewer.clear();" in load
assert "function info = reloadSignalEditor" in helper
assert "save(staged, '-struct', 'scenarioData')" in helper
update = load.split("function generatedInfo = generateHarness()",1)[1].split("elseif updateAll",1)[1].split("else",1)[0]
assert "existingHarness, @checkCancel, selectedCases, @publishMergedWorkbook, true" in update
assert "buildSingleHarness" not in update
assert "Simulink.ModelReference.refresh(cut)" in helper
assert "idx = find(keys == wire.Key)" in helper
assert "copyfile(fullfile(backup,matName),matFile,'f')" in helper
print("PASS: structural update targets the existing harness and restores named editor connections")

assert 'pendingList' not in src and 'pendingCatalog' not in src
assert 'selected = excelNames;' in load and 'testcaseList.Data' not in load
