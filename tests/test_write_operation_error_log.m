function test_write_operation_error_log()
%TEST_WRITE_OPERATION_ERROR_LOG Run with repository and tests directories on the MATLAB path.
root = tempname;
mkdir(root);
cleanup = onCleanup(@() rmdir(root,'s')); %#ok<NASGU>
text = ["Run Test failed"; "  Cause 1: Lỗi bus"; "    Chân ra 2"];
first = writeOperationErrorLog(root,text);
second = writeOperationErrorLog(root,repmat("Another run",2,1));

assert(strcmp(fileparts(first),fullfile(root,'output')));
assert(~strcmp(first,second));
for path = {first,second}
    [~,name,extension] = fileparts(path{1});
    assert(~isempty(regexp([name extension], ...
        '^ErrorLog_\d{8}_\d{6}_\d{3}\.txt$', 'once')));
end
fid = fopen(first,'rb');
fileCleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
bytes = fread(fid,Inf,'*uint8').';
clear fileCleanup
assert(strcmp(native2unicode(bytes,'UTF-8'),char(join(text,newline)+newline)));
end
