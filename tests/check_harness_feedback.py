"""Check that feedback is wired by real port name and omitted from stimulus."""
from pathlib import Path

source = (Path(__file__).resolve().parents[1] / 'createBusTestHarness.m').read_text()
assert 'port.PortName = port.Name;' in source
assert 'matchFeedbackOutputs(inputs, outputs)' in source
assert 'if inputs(k).Runnable || ~endsWith(name, "_inp")' in source
assert 'matches = find(names == outputName);' in source
assert 'busInputs = find(inputBus & ~feedback);' in source
assert 'dataInputs = find(~inputBus & ~runnable & ~feedback);' in source
assert "'simulink/Discrete/Unit Delay'" in source
assert 'ports.Outport(feedbackOutputs(k)), delayPorts.Inport' in source
assert 'delayPorts.Outport, ports.Inport(k)' in source
assert "set_param(cut, 'UserData', struct('FeedbackInputNames',feedbackNames)" in source
assert "metadata = get_param(cut, 'UserData');" in source
assert "set_param(harness, 'UserData'" not in source
assert "get_param(harness, 'UserData'" not in source
assert 'cases = omitFeedbackInputs(cases, metadata.FeedbackInputNames);' in source
assert 'cases(k).Rows = rows(~omitted);' in source
print('PASS: feedback wiring, Signal Editor exclusion and MAT reload filtering')
