"""Guard the single testcase selector and mixed waveform navigation."""
from pathlib import Path
s = (Path(__file__).resolve().parents[1] / 'testDataViewer.m').read_text()
assert s.count('uitab(signalTabs') == 2 and 'uitable(chooser' not in s
assert 'uitable(inputGrid' in s and 'uitable(outputGrid' in s and s.count('uislider(') == 1
assert 'viewer.select = @selectScenario' in s
assert 'ax.InnerPosition' in s and 'removePlot(s)' in s and 'clearPlots()' in s
body = s.split('function displayCase(name)')[1].split('function updateSignalChoices')[0]
for key in ['state.CheckedSignals = strings(0,1)', 'state.OutputChoices = strings(0,1)',
            'updateSignalChoices();', 'updateOutputChoices();', 'render();']:
    assert key in body
assert 'traces = [traces;num2cell(signals(:))]' in s
assert 'goodSignals{end+1,1} = s;' in s and 's = v.CurrentSignals{k};' in s
assert "if ~isfield(s,'Time') && s.Integration" in s
assert 'changeCursor(v.CursorValue);' in s
assert 'state.CheckedSignals = unique([state.CheckedSignals(:);name]' in s
print('PASS: one testcase and shared cursor for mixed input/output waveforms')
