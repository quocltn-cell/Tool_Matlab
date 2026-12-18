function test_workspace_smoke()
% Run in MATLAB with the tool folder on the path. No project files needed.
app = BusHarnessApp();
cleanup = onCleanup(@() delete(app)); %#ok<NASGU>
drawnow;
assert(numel(findall(app,'Type','uitab')) == 2);
press(app,'Hide Explorer');
press(app,'Show Explorer');
press(app,'Show Execution Log');
press(app,'Hide Execution Log');
press(app,'Clear View');
press(app,'…');
dlg = findall(groot,'Type','figure','Name','Settings','Visible','on');
assert(isscalar(dlg));
for label = ["New Project","Open Project","Save Project","Close Project"]
    assert(isscalar(findall(dlg,'Text',char(label))));
end
press(dlg,'Close');
assert(strcmp(dlg.Visible,'off'));
end

function press(fig,label)
button = findall(fig,'Text',label);
assert(isscalar(button));
feval(button.ButtonPushedFcn,button,[]);
drawnow;
end
