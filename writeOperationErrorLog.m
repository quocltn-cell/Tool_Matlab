function path = writeOperationErrorLog(projectRoot, lines)
%WRITEOPERATIONERRORLOG Save a failed operation log as a new UTF-8 text file.
folder = fullfile(projectRoot,'output');
if ~isfolder(folder)
    [ok, detail] = mkdir(folder);
    if ~ok
        error('BusHarnessApp:ErrorLogFolder','Cannot create "%s": %s',folder,detail);
    end
end
stamp = datetime('now','Format','yyyyMMdd_HHmmss_SSS','TimeZone','local');
staged = [tempname(folder) '.tmp'];
stagedCleanup = onCleanup(@() removeStagedLog(staged)); %#ok<NASGU>

[fid, detail] = fopen(staged,'wb');
if fid == -1
    error('BusHarnessApp:ErrorLogOpen','Cannot open "%s": %s',staged,detail);
end
try
    lines = string(lines);
    content = unicode2native(char(join(lines(:),newline) + newline),'UTF-8');
    count = fwrite(fid,content,'uint8');
    detail = ferror(fid);
catch failure
    fclose(fid);
    rethrow(failure);
end
closed = fclose(fid);
if count ~= numel(content) || closed ~= 0
    error('BusHarnessApp:ErrorLogWrite','Cannot write complete log to "%s": %s',staged,detail);
end
% Reserve the name before replacing the empty file, even across app sessions.
while true
    path = fullfile(folder,['ErrorLog_' char(stamp) '.txt']);
    destination = java.io.File(path);
    if destination.createNewFile()
        break
    end
    stamp = stamp + milliseconds(1);
end
try
    [ok, detail] = movefile(staged,path,'f');
    if ~ok
        error('BusHarnessApp:ErrorLogInstall','Cannot move "%s" to "%s": %s',staged,path,detail);
    end
catch failure
    destination.delete();
    rethrow(failure);
end
end

function removeStagedLog(staged)
if isfile(staged)
    delete(staged);
end
end
