function [name,setting] = setHarnessCoverage(file,enabled)
% Apply coverage to the project harness and preserve pending manual edits.
[found,info] = fileattrib(char(file));
if ~found
    error('BusHarnessApp:CoverageHarness','Cannot locate harness "%s".',file);
end
[~,name] = fileparts(info.Name);
if ~bdIsLoaded(name)
    load_system(info.Name);
end
if ~strcmpi(get_param(name,'FileName'),info.Name)
    error('BusHarnessApp:CoverageHarness', ...
        'A different harness named "%s" is loaded. Expected "%s".',name,info.Name);
end

setting = 'off';
if enabled, setting = 'on'; end
try
    parameter = 'CovEnable';
    previous = get_param(name,parameter);
catch issue
    % Older releases expose the recording switch as RecordCoverage.
    try
        parameter = 'RecordCoverage';
        previous = get_param(name,parameter);
    catch legacyIssue
        if ~enabled, setting = 'unavailable'; return; end
        rethrow(addCause(issue,legacyIssue));
    end
end
if strcmpi(previous,setting), return; end
status = get_param(name,'SimulationStatus');
if ~strcmp(status,'stopped')
    error('BusHarnessApp:CoverageBusy', ...
        'Harness "%s" is %s. Stop simulation and exit Fast Restart before changing coverage.',name,status);
end
wasDirty = strcmp(get_param(name,'Dirty'),'on');
set_param(name,parameter,setting);
try
    actual = get_param(name,parameter);
    if ~strcmpi(actual,setting)
        error('BusHarnessApp:CoverageMismatch', ...
            'Harness "%s" returned %s=%s after requesting %s.',name,parameter,actual,setting);
    end
    if ~wasDirty
        save_system(name);
    end
catch failure
    try
        set_param(name,parameter,previous);
    catch restoreFailure
        failure = addCause(failure,restoreFailure);
    end
    rethrow(failure);
end
end
