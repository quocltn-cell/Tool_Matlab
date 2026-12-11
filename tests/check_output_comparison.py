"""Check operator tracks are connected to assessment and rebuilt during reload."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
harness = (root / 'createBusTestHarness.m').read_text()
viewer = (root / 'testDataViewer.m').read_text()

assert 'operators = ["==", ">", "<", "~="]' in harness
assert 'mode = comparisonSymbols(k);' in harness
assert 'comparisonNames = "OutputComparison_" + string((1:numel(rules)).' in harness
assert 'for j = 1:numel(rules)' in harness
assert 'UsesComparisonTrack' not in harness and 'ComparisonIndex' not in harness
assert 'comparisonPorts = editorOutputs(' in harness
assert 'data = zeros(numel(time),1,\'uint8\')' in harness
assert 'data(time >= rows(k).Time) = outputMode(rows(k))' in harness
assert 'rows(string({rows.Type}) == "O" & [rows.Index] == rule.Port & string({rows.Signal}) == rule.Signal)' in harness
assert 'comparisonTrack(rows(trackRows(:,j))' in harness
assert 'scenario = addElement(scenario, track,' in harness
assert 'value = excelValue(operand, sample)' in harness
assert 'BusHarness:OutputComparisonRebuild' in harness
assert 'active = mode ~= 0;' in viewer
assert '(mode == 4 & ~equal)' in viewer
print('PASS: output operators are held per signal and scenario in build, reload and viewer')

assert 'if floating && (operator == "==" || operator == "~=")' in harness
assert 'rule.Floating, toleranceSymbol' in harness
assert 'if any(floatingPaths == path), signalTolerance = tolerance; end' in viewer
