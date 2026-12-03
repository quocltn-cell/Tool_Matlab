function test_write_run_error_log()
%TEST_WRITE_RUN_ERROR_LOG Run with repository and tests directories on the MATLAB path.
root = tempname;
mkdir(root);
cleanup = onCleanup(@() rmdir(root,'s')); %#ok<NASGU>
text = ["Run Test failed"; "  Cause 1: Lỗi bus"; "    Chân ra 2"];
first = writeRunErrorLog(root,text);
second = writeRunErrorLog(root,repmat("Another run",2,1));

assert(strcmp(fileparts(first),fullfile(root,'output')));
assert(endsWith(first,'.txt') && ~strcmp(first,second));
fid = fopen(first,'rb');
fileCleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
bytes = fread(fid,Inf,'*uint8').';
clear fileCleanup
assert(strcmp(native2unicode(bytes,'UTF-8'),char(join(text,newline)+newline)));
end
