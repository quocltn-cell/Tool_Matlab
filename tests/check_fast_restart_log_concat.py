"""Regression for incompatible-sized MATLAB char-vector concatenation."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
s = (root / 'BusHarnessApp.m').read_text()
assert "appendTestLog(['Live results: one iteration per Test Manager run; ' ..." in s
assert "'Fast Restart compile reuse is not guaranteed.']);" in s
assert "appendTestLog('Live results: one iteration per Test Manager run; ' + ..." not in s
assert (root / 'VERSION').read_text().strip() == '1.6.1'
print('PASS: Fast Restart Run Log avoids char + char')
