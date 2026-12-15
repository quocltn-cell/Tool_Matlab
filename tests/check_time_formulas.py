"""Static regression guard for time formulas in Build Harness and Reload."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
src = (root / 'createBusTestHarness.m').read_text(encoding='utf-8')
parser = (root / 'testcaseTimeFormula.m').read_text(encoding='utf-8')
grid = (root / 'testcaseFormulaTimeline.m').read_text(encoding='utf-8')
assert 'toolVersion = simulinkTestingVersion();' in src
assert 'rebuildExistingMatScenarios(cases, matFile, previous.(oldScenario)' in src
assert "str2double(get_param(harness, 'FixedStep'))" in src
assert 'time = testcaseFormulaTimeline(' in src
assert src.count('testcaseFormulaTimeline(') == 2, 'Build and Reload must both expand the time grid'
samples = (root / 'testcaseFormulaSamples.m').read_text(encoding='utf-8')
assert src.count('testcaseFormulaSamples(') == 2
assert src.count('validateSignalValueRange(formulaValue, sample)') == 2
assert src.count('data(indices,1) = cast(formulaValue') == 2
assert 'testcaseTimeFormula(row.Value,row.Type)' in samples
assert 'testcaseTimeFormula(updates(k).Value,updates(k).Type)' in grid
assert "strcmpi(clock,'EnableTime')" in samples
assert 'time < rows(k+1).Time' in samples
assert 'min(values,limit)' in samples and 'max(values,limit)' in samples
assert 'CurrentTime|EnableTime' in parser
assert 'regexpi(' in parser and 'eval(' not in parser
assert "{'stopped','initialized','compiled'}" in src
assert '250000' in grid and 'grid = (0:count)' in grid
print('PASS: Build/Reload both support safe time formulas with fixed-step samples and range validation')
