function comparisons = outputComparisonSignals(dataset)
% Locate the generated comparator tracks without relying on signal names.
comparisons = struct('Index',{},'Bus',{},'Signal',{},'Track',{});
for index = 1:dataset.numElements
    track = getElement(dataset,index);
    if isa(track,'Simulink.SimulationData.Signal')
        track = track.Values;
    end
    if isa(track,'timeseries') && isstruct(track.UserData) && ...
            isscalar(track.UserData) && isfield(track.UserData,'OutputComparisonBus') && ...
            isfield(track.UserData,'OutputComparisonSignal')
        comparisons(end+1) = struct('Index',index, ... %#ok<AGROW>
            'Bus',track.UserData.OutputComparisonBus, ...
            'Signal',track.UserData.OutputComparisonSignal,'Track',track);
    end
end
end
