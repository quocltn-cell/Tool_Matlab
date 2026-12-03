function [comparisons, events] = outputComparisonSignals(dataset)
% Locate the generated comparator tracks without relying on signal names.
comparisons = struct('Index',{},'Bus',{},'Signal',{},'Track',{},'IsEventTime',{},'IsWindow',{});
events = comparisons;
for index = 1:dataset.numElements
    track = getElement(dataset,index);
    if isa(track,'Simulink.SimulationData.Signal')
        track = track.Values;
    end
    if isa(track,'timeseries') && isstruct(track.UserData) && ...
            isscalar(track.UserData) && isfield(track.UserData,'OutputComparisonBus') && ...
            isfield(track.UserData,'OutputComparisonSignal')
        isEvent = isfield(track.UserData,'OutputComparisonEventTime') && track.UserData.OutputComparisonEventTime;
        isWindow = isfield(track.UserData,'OutputComparisonWindow') && track.UserData.OutputComparisonWindow;
        item = struct('Index',index, ...
            'Bus',track.UserData.OutputComparisonBus, ...
            'Signal',track.UserData.OutputComparisonSignal,'Track',track,'IsEventTime',isEvent, ...
            'IsWindow',isWindow);
        if isEvent
            events(end+1) = item; %#ok<AGROW>
        else
            comparisons(end+1) = item; %#ok<AGROW>
        end
    end
end
end
