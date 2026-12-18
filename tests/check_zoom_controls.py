"""Static regression test for synchronized SDI-style navigation in the Data view.
Run: python tests/check_zoom_controls.py
"""
from pathlib import Path
s = (Path(__file__).resolve().parents[1] / 'testDataViewer.m').read_text()
assert s.count('uitabgroup(signalHost)') == 1 and s.count('uislider(') == 1
assert "rightGrid = uigridlayout(parent,[5 1]" in s
for control in ('Zoom In','Zoom Time','Zoom Y',
                'Fit [ ]','Fit X','Fit Y'):
    assert "'" + control + "'" in s, control
for key in ('function selectAxis(ax)','function changeZoom(kind)',
            'function fitView(dimension)','function setSharedX(limits)',
            'function refreshZoomCursors()',
            'function limits = scaleXWithin','function limits = paddedSignalY'):
    assert key in s, key
assert 'v.FocusedAxis = index;' in s
assert "v.Axes{end+1} = ax;" in s
assert "v.DataYLimits(end+1,:) = fullY;" in s
assert "v.FullXLim = [plotStart plotEnd];" in s
assert 'changeCursor(v.CursorValue);' in s
assert 'v.Markers{index}.YData = ylim(v.Axes{index});' in s
assert 'trace.ButtonDownFcn = @(~,~) clickAxis([],ax);' in s
assert 'v.Cursor.Limits = [plotStart plotEnd];' in s
print('PASS: shared toolbar, X sync, focused subplot Y, fit behavior, cursor refresh')
