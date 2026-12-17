"""Regression: scrollable Run Log, imported testcase tree."""
from pathlib import Path
s = (Path(__file__).resolve().parents[1]/'BusHarnessApp.m').read_text(encoding='utf-8')
assert "testLayout = uigridlayout(testTab, [4 3]" in s
assert "'RowHeight', {30, '1x', 8, '1x'}" in s
assert "verticalSplit = uipanel(testLayout" in s
assert "horizontalSplit = uipanel(testLayout" in s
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
assert 'runCases(rows.TestCase(idx))' in s and 'rows.Selected = rows.TestCase == singleCase' in s
assert 'runVerdicts(caseIndex) = "pass"' in s and 'runVerdicts(caseIndex) = "fail"' in s
assert 'one.Name = scenarios(idx)' in s and 'sourceCases(match)' in s
update = s.split('function updateOneScenario',1)[1].split('function refreshSelectAllButtons',1)[0]
assert 'createBusTestHarness(' in update and '@checkCancel,one)' in update
assert 'writeMergedWorkbook' not in update and 'runVerdicts(idx) = ""' in update
assert 'oncontextmenu' in tree and 'search.oninput' in tree
assert 'textContent' in tree and 'innerHTML' not in tree
print('PASS: Run Test tree, status mapping and single-case actions')
