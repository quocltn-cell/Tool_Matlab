function path = writeOperationErrorLog(projectRoot, operation, lines)
%WRITEOPERATIONERRORLOG Save a failed operation log as a new UTF-8 text file.
folder = fullfile(projectRoot,'output');
if ~isfolder(folder)
    [ok, detail] = mkdir(folder);
    if ~ok
        error('BusHarnessApp:ErrorLogFolder','Cannot create "%s": %s',folder,detail);
    end
end
staged = [tempname(folder) '.tmp'];
[~, suffix] = fileparts(staged);
stamp = char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
prefix = regexprep(char(operation), '[^A-Za-z0-9]+', '_');
path = fullfile(folder,[prefix '_Error_' stamp '_' suffix '.txt']);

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
[ok, detail] = movefile(staged,path);
if ~ok
    error('BusHarnessApp:ErrorLogInstall','Cannot move "%s" to "%s": %s',staged,path,detail);
end
end
