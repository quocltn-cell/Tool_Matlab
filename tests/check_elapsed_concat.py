"""Regression: MATLAB char arrays must not be combined with + for elapsed strings."""
from pathlib import Path
src = (Path(__file__).resolve().parents[1] / 'BusHarnessApp.m').read_text()
expected = (
    "runElapsedLabel.Text = sprintf('Run elapsed: %s',formatElapsedHMS(toc(runMonitorStarted)))",
    "appendTestLog(sprintf('Run elapsed: %s',formatElapsedHMS(toc(runMonitorStarted)))",
    "sprintf('Run elapsed before error: %s',formatElapsedHMS(toc(runMonitorStarted)))",
)
assert src.count(expected[0]) == 2, 'Live timer and final stop must both use sprintf'
assert src.count(expected[1]) == 1
assert src.count(expected[2]) == 1
for old in ("'Elapsed: ' + formatElapsedHMS(",
            "'Run elapsed: ' + formatElapsedHMS(",
            "'Run elapsed before error: ' + formatElapsedHMS("):
    assert old not in src
assert 'function stopRunMonitor()' in src
assert 'function updateRunMonitor()' in src
print('PASS: elapsed messages use safe MATLAB character concatenation')
