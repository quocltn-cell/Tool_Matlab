"""Guard live output list filtering and selection across searches."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
viewer = (root / 'testDataViewer.m').read_text()
helper = (root / 'filterOutputSignals.m').read_text()
assert 'signalSearch.ValueChangingFcn' in viewer and 'filterOutputList(evt.Value)' in viewer
body = viewer.split('function filterOutputList(query)',1)[1].split('function colors = outputRowColors',1)[0]
assert 'filterOutputSignals(outputNames,outputColors,state.OutputChoices,query)' in body
assert 'render(' not in body and 'pairOutputs(' not in body
assert 'colors = colors(keep)' in helper and 'ismember(visible,selected)' in helper
assert 'name = rows.Signal(row)' in viewer
assert 'unique([state.OutputChoices(:);name]' in viewer
assert 'state.OutputChoices(state.OutputChoices == name) = []' in viewer
assert 'filterInputList(evt.Value)' in viewer and 'filterOutputSignals(inputNames' in viewer
print('PASS: output list search keeps selected traces and cached colors')
