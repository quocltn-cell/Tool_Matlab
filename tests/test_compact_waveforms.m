function test_compact_waveforms()
% Exercise the real viewer with synthetic model logs, without a Simulink run.
fig = uifigure('Position',[40 50 1080 550]);
cleanup = onCleanup(@() delete(fig)); %#ok<NASGU>
grid = uigridlayout(fig,[1 2],'ColumnWidth',{285,'1x'});
signals = uipanel(grid);
plots = uipanel(grid);
viewer = testDataViewer(plots,@(lines) disp(lines),signals);
for i = 1:7
    traces(i) = struct('Name',sprintf('Bus.Signal%d',i),'Time',[0;1;2], ...
        'Data',[0;i;0]); %#ok<AGROW>
end
result = struct('Name','Demo','Status','Passed','OutputStatus','Passed', ...
    'Signals',traces,'Diagnostic','');
file = [tempname '.mat'];
viewer.setResults(result,file,0.1,0,0,strings(0,1));
viewer.select("Demo","Demo",file);
tab = findall(signals,'Title','Output');
tab.Parent.SelectedTab = tab;
list = findall(tab,'Type','uitable');
for i = 1:7
    feval(list.CellEditCallback,list,struct('Indices',[i 1],'NewData',true));
end
drawnow;
ruler = findall(plots,'Tag','SharedTimeAxis');
axesList = findall(plots,'Tag','SignalAxis');
assert(isscalar(ruler) && numel(axesList)==7);
for ax = reshape(axesList,1,[])
    assert(isempty(ax.XTickLabel) && isequal(ax.XLim,ruler.XLim));
    assert(all(abs(ax.InnerPosition([1 3])-ruler.InnerPosition([1 3])) < 1));
end
slider = findall(plots,'Type','uislider');
feval(slider.ValueChangingFcn,slider,struct('Value',1));
markers = findall(plots,'Tag','TimeCursor');
assert(numel(markers)==7 && all(arrayfun(@(m) all(m.XData==1),markers)));
buttons = findall(plots,'Text','×');
assert(numel(buttons)==7);
feval(buttons(1).ButtonPushedFcn,buttons(1),[]);
drawnow;
assert(numel(findall(plots,'Tag','SignalAxis'))==6 && nnz(list.Data.Selected)==6);
end
