function [name,setting,source] = setHarnessCoverage(file,enabled,modelFile)
% Synchronize the harness and its Model block without saving the source model.
if nargin < 3, modelFile = ''; end
name = loadExactModel(file);
source = get_param([name '/Model Under Test'],'ModelName');
if ~isempty(modelFile)
    [~,expected] = fileparts(char(modelFile));
    if ~strcmp(expected,source)
        error('BusHarnessApp:CoverageModel', ...
            'Harness "%s" references "%s", but the project selects "%s".',name,source,modelFile);
    end
    loadExactModel(modelFile);
elseif ~bdIsLoaded(source)
    load_system(source);
end

setting = 'off';
if enabled, setting = 'on'; end
harnessSwitch = coverageSwitch(name,enabled);
sourceSwitch = coverageSwitch(source,enabled);
if isempty(harnessSwitch) || isempty(sourceSwitch)
    setting = 'unavailable';
    return
end
% Snapshot both configurations before changing either. EntireSystem includes
% the top model and supported references even after a previous filtered run.
options = {name,harnessSwitch,setting; source,sourceSwitch,setting};
if enabled
    options(end+1,:) = {name,'CovScope','EntireSystem'};
    options(end+1,:) = {name,'CovModelRefEnable','on'};
end
previous = cell(size(options,1),1);
for k = 1:numel(previous)
    previous{k} = get_param(options{k,1},options{k,2});
end
changed = ~strcmpi(previous,options(:,3));
if ~any(changed), return; end
wasDirty = strcmp(get_param(name,'Dirty'),'on');
applied = [];
try
    for k = 1:numel(previous)
        model = options{k,1};
        parameter = options{k,2};
        if strcmpi(get_param(model,parameter),options{k,3}), continue; end
        status = get_param(model,'SimulationStatus');
        if ~strcmp(status,'stopped')
            error('BusHarnessApp:CoverageBusy', ...
                'Model "%s" is %s. Stop simulation and exit Fast Restart before changing coverage.',model,status);
        end
        set_param(model,parameter,options{k,3});
        applied(end+1) = k; %#ok<AGROW>
    end
    for k = 1:numel(previous)
        actual = get_param(options{k,1},options{k,2});
        if ~strcmpi(actual,options{k,3})
            error('BusHarnessApp:CoverageMismatch', ...
                'Model "%s" returned %s=%s after requesting %s.', ...
                options{k,1},options{k,2},actual,options{k,3});
        end
    end
    if ~wasDirty && any(changed & strcmp(options(:,1),name))
        save_system(name);
    end
catch failure
    for k = fliplr(applied)
        try
            set_param(options{k,1},options{k,2},previous{k});
        catch restoreFailure
            failure = addCause(failure,restoreFailure);
        end
    end
    rethrow(failure);
end
end

function name = loadExactModel(file)
[found,info] = fileattrib(char(file));
if ~found
    error('BusHarnessApp:CoverageHarness','Cannot locate model "%s".',file);
end
[~,name] = fileparts(info.Name);
if ~bdIsLoaded(name), load_system(info.Name); end
if ~strcmpi(get_param(name,'FileName'),info.Name)
    error('BusHarnessApp:CoverageHarness', ...
        'A different model named "%s" is loaded. Expected "%s".',name,info.Name);
end
end

function parameter = coverageSwitch(model,enabled)
try
    parameter = 'CovEnable';
    get_param(model,parameter);
catch issue
    try
        parameter = 'RecordCoverage';
        get_param(model,parameter);
    catch legacyIssue
        if ~enabled, parameter = ''; return; end
        rethrow(addCause(issue,legacyIssue));
    end
end
end
