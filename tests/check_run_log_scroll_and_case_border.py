"""Regression: scrollable Run Log, imported testcase tree."""
from pathlib import Path
s = (Path(__file__).resolve().parents[1]/'BusHarnessApp.m').read_text(encoding='utf-8')
assert "uitabgroup" not in s
assert "settings = uifigure" in s and "showSettings" in s
assert "explorer = uigridlayout(body" in s
assert "testLog = uipanel(body,'Title','Execution Log'" in s
assert "buildLogArea" not in s and s.count("uihtml(testLogLayout") == 1
for old in ('logSplitSlider', 'splitHeightLabel', 'resizeRunLog', "'Log height'"):
    assert old not in s, old
assert "richRunLog = uihtml(testLogLayout" in s
assert "richRunLog.Layout.Row = 3;" in s
assert "'RowHeight',{30,24,'1x'}" in s
tree = (Path(__file__).resolve().parents[1]/'runCaseTree.html').read_text()
assert 'overflow:auto' in tree
assert 'testcaseRows = uihtml(testcaseGrid' in s
assert 'runCaseTree.html' in s
assert 'testcaseRows.Data = jsonencode(payload)' in s
assert 'runCatalog = newCatalog' in s and 'entries(positions)' in s
assert 'runCases(rows.TestCase(idx))' in s and 'rows.Selected = ismember(rows.TestCase,singleCase)' in s
assert 'runVerdicts(caseIndex) = "pass"' in s and 'runVerdicts(caseIndex) = "fail"' in s
assert 'one.Name = scenarios(idx(pos))' in s and 'sourceCases(match)' in s
update = s.split('function updateScenarios',1)[1].split('function refreshSelectAllButtons',1)[0]
assert 'createBusTestHarness(' in update and '@checkCancel,updates)' in update
assert 'writeMergedWorkbook' not in update and 'runVerdicts(idx) = ""' in update
assert 'oncontextmenu' in tree and 'search.oninput' in tree
assert 'textContent' in tree and 'innerHTML' not in tree
print('PASS: Run Test tree, status mapping and single-case actions')
assert 'sameSheet = sameBook & reshape(string({runCatalog.Sheet})' in s
assert 'runCases(rows.TestCase(sameSheet))' in s
assert 'updateScenarios(find(sameSheet))' in s and 'updateScenarios(find(sameBook))' in s
assert 'dataViewer.select(scenarios(idx),activeCase,file)' in s
assert 'data.TestSettings = struct(' in s and "isfield(data,'TestSettings')" in s
assert 'updates = vertcat(prepared{:})' in update and update.count('createBusTestHarness(') == 1
