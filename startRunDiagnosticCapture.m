function stop = startRunDiagnosticCapture()
%STARTRUNDIAGNOSTICCAPTURE Collect Simulink's separate Diagnostic Viewer log.
% The returned function stops capture and returns the messages once.
file = [tempname '.txt'];
active = false;
finished = false;
messages = strings(0,1);
try
    % Use the session encoding for compatibility with older releases.
    sldiagviewer.diary(file);
    active = true;
catch failure
    messages = string(buildFailureLines(failure,'Could not start Diagnostic Viewer capture'));
end
stop = @finish;

    function lines = finish()
        lines = strings(0,1);
        if finished, return; end
        finished = true;
        if active
            try
                sldiagviewer.diary('off');
            catch failure
                messages = [messages; string(buildFailureLines(failure,'Could not stop Diagnostic Viewer capture'))];
            end
        end
        if isfile(file)
            try
                captured = string(fileread(file));
                if strlength(strtrim(captured)) > 0
                    messages = [messages; "Simulink Diagnostic Viewer"; reshape(splitlines(captured),[],1)];
                end
                delete(file);
            catch failure
                messages = [messages; string(buildFailureLines(failure,'Could not read or remove Diagnostic Viewer capture'))];
            end
        end
        lines = messages;
    end
end
