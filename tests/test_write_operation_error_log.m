function test_write_operation_error_log()
%TEST_WRITE_OPERATION_ERROR_LOG Run with repository and tests directories on the MATLAB path.
root = tempname;
mkdir(root);
cleanup = onCleanup(@() rmdir(root,'s')); %#ok<NASGU>
text = ["Run Test failed"; "  Cause 1: Lỗi bus"; "    Chân ra 2"];
first = writeOperationErrorLog(root,"Run Test",text);
second = writeOperationErrorLog(root,"Run Test",repmat("Another run",2,1));

assert(strcmp(fileparts(first),fullfile(root,'output')));
build = writeOperationErrorLog(root,"Build Harness",text);
load = writeOperationErrorLog(root,"Load Testcase to Harness",text);
assert(startsWith(string(build),string(fullfile(root,'output','Build_Harness_Error_'))));
assert(startsWith(string(load),string(fullfile(root,'output','Load_Testcase_to_Harness_Error_'))));
assert(endsWith(first,'.txt') && ~strcmp(first,second));
fid = fopen(first,'rb');
fileCleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
bytes = fread(fid,Inf,'*uint8').';
clear fileCleanup
assert(strcmp(native2unicode(bytes,'UTF-8'),char(join(text,newline)+newline)));
end
