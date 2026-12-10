function [signals,diagnostic,errors] = collectSdiModelSignals(runObj, modelBlock)
%COLLECTSDIMODELSIGNALS Return plottable SDI leaves, including bus children.
% Input is one Simulink.sdi.Run from TestIterationResult.getOutputRuns.
signals = struct('Name',{},'Time',{},'Data',{});
messages = strings(0,1);
errors = strings(0,1);
try
    entries = getAllSignals(runObj);
catch err
    messages(end+1,1) = "getAllSignals failed: " + string(err.message);
    errors = string(buildFailureLines(err,'getAllSignals failed'));
    try
        n = double(runObj.SignalCount);
        entries = [];
        for k=1:n
            entries = [entries;getSignalByIndex(runObj,k)]; %#ok<AGROW>
        end
    catch nested
        errors = [errors; string(buildFailureLines(nested,'getSignalByIndex failed'))];
        diagnostic = strjoin([messages;"getSignalByIndex failed: " + string(nested.message)],' | ');
        return
    end
end
seen = containers.Map('KeyType','double','ValueType','logical');
rootNames = strings(0,1);
drivers = strings(0,1);
driverPorts = [];
ref = get_param(modelBlock,'ModelName');
load_system(ref);
outports = find_system(ref,'SearchDepth',1,'BlockType','Outport');
for k = 1:numel(outports)
    rootNames(end+1,1) = string(outports{k}); %#ok<AGROW>
    ports = get_param(outports{k},'PortHandles');
    line = get_param(ports.Inport(1),'Line');
    if line <= 0, continue; end
    src = get_param(line,'SrcPortHandle');
    if src <= 0, continue; end
    drivers(end+1,1) = string(get_param(src,'Parent')); %#ok<AGROW>
    driverPorts(end+1,1) = str2double(string(get_param(src,'PortNumber'))); %#ok<AGROW>
end
% Visit composite signals before their leaves so bus-qualified names survive.
composite = arrayfun(@(sig) ~isempty(sig.Children),entries);
order = [find(composite(:));find(~composite(:))];
for k=reshape(order,1,[])
    try
        path = string(entries(k).BlockPath);
        hierarchy = string(entries(k).FullBlockPath);
        if ~isscalar(path), continue; end
        referenced = any(hierarchy(:) == string(modelBlock));
        atOutput = any(rootNames == path);
        port = str2double(string(entries(k).PortIndex));
        atDriver = isscalar(port) && any(drivers == path & driverPorts == port);
        if path ~= string(modelBlock) && ~(referenced && (atOutput || atDriver)), continue; end
        pieces = flattenSdiSignal(entries(k),"",0,seen);
        signals = [signals;pieces]; %#ok<AGROW>
    catch err
        errors = [errors; string(buildFailureLines(err,"SDI element " + string(k)))]; %#ok<AGROW>
        messages(end+1,1) = "SDI element " + string(k) + ...
            " (" + string(err.identifier) + "): " + string(err.message); %#ok<AGROW>
    end
end
if isempty(signals)
    messages(end+1,1) = "No recorded output signal identified at " + string(modelBlock);
end
diagnostic = char(strjoin(messages,' | '));
end

function output = flattenSdiSignal(sig,parent,depth,seen)
output = struct('Name',{},'Time',{},'Data',{});
id = double(sig.ID);
if depth>20 || isKey(seen,id), return; end
seen(id) = true;
name = "";
try, name = string(sig.Name); catch, end
if numel(name)~=1 || strlength(name)==0, name="Signal"; end
if strlength(parent)>0
    % Avoid duplicated paths if the child already carries the full path.
    if ~startsWith(lower(name),lower(parent)+".")
        name = parent + "." + name;
    end
end
children = sig.Children;
if ~isempty(children)
    for k=1:numel(children)
        output = [output;flattenSdiSignal(children(k),name,depth+1,seen)]; %#ok<AGROW>
    end
    if ~isempty(output), return; end
end
try
    value = sig.Values;
    if ~isempty(value)
        output = flattenTestSignals(value,name);
    end
catch
    % Bus root can lack Values; its Children are still plottable.
end
end
