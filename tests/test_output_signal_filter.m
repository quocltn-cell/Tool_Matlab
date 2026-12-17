function test_output_signal_filter()
% Search is independent of plot selection, including duplicate leaf names.
names = ["BusA.Power.Ready";"BusB.Power.Ready";"BusA.Speed";"BusB.Current"];
colors = [-1;1;0;1];
chosen = names([1 3]);
[rows,c] = filterOutputSignals(names,colors,chosen,"  rEaDy  ");
assert(isequal(rows.Signal,names(1:2)));
assert(isequal(rows.Selected,[true;false]) && isequal(c,[-1;1]));
[rows,c] = filterOutputSignals(names,colors,chosen,"ready BusB/Power");
assert(height(rows)==1 && rows.Signal=="BusB.Power.Ready" && ~rows.Selected && c==1);
chosen = [chosen;rows.Signal];
[rows,c] = filterOutputSignals(names,colors,chosen,"notfound");
assert(height(rows)==0 && isempty(c));
[rows,c] = filterOutputSignals(names,colors,chosen,"");
assert(isequal(rows.Signal,names) && isequal(c,colors));
assert(isequal(rows.Selected,[true;true;true;false]));
[rows,c] = filterOutputSignals(strings(0,1),zeros(0,1),strings(0,1),"x");
assert(isempty(rows) && isempty(c));
end
