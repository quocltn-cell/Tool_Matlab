"""Static regression test for synchronized SDI-style navigation in the Data view.
Run: python tests/check_zoom_controls.py
"""
from pathlib import Path
s = (Path(__file__).resolve().parents[1] / 'testDataViewer.m').read_text()
assert s.count('uitabgroup(signalHost)') == 1 and s.count('uislider(') == 1
assert "rightGrid = uigridlayout(parent,[6 1]" in s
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

assert s.count(".XLabel.String = 'Time (s)'") == 1
assert 'timeAxis = uiaxes(timeHost' in s and 'xlim(timeAxis,limits)' in s
assert 'ax.XTickLabel = {};' in s and 'pos = view.Axes{1}.InnerPosition;' in s
assert "ax.InnerPosition = [left 1" in s and "'RowSpacing',0" in s
assert "uiimage(p,'ImageSource',closeIcon,'Position',[3 3 20 20]" in s
assert '''ImageClickedFcn',@(~,~) runDataAction("Remove waveform",@() removePlot(s))''' in s
assert (Path(__file__).resolve().parents[1] / 'icons' / 'close.svg').is_file()
assert "'Text','Remove'" not in s and "setSharedX(previousX)" in s
