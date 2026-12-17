function [rows,colors] = filterOutputSignals(names,colors,selected,query)
% Filter the visible list only. Match every word in the full Excel signal path.
names = string(names(:));
paths = lower(replace(names,"/","."));
words = split(lower(replace(strtrim(string(query)),"/",".")));
keep = true(size(names));
for k = 1:numel(words)
    if strlength(words(k)) > 0
        keep = keep & contains(paths,words(k));
    end
end
visible = names(keep);
rows = table(ismember(visible,selected),visible,'VariableNames',{'Selected','Signal'});
colors = colors(keep);
end
