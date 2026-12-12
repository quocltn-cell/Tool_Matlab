function test_harness_coverage()
% Requires Simulink and Simulink Coverage.
root = tempname;
mkdir(root);
[~,id] = fileparts(root);
name = matlab.lang.makeValidName(['coverage_' id]);
file = fullfile(root,[name '.slx']);
new_system(name);
cleanup = onCleanup(@() removeModel(name,root)); %#ok<NASGU>
set_param(name,'CovEnable','off');
save_system(name,file);
close_system(name,0);
setHarnessCoverage(file,true);
close_system(name,0);
load_system(file);
assert(strcmp(get_param(name,'CovEnable'),'on'));
add_block('built-in/Constant',[name '/ManualEdit']);
setHarnessCoverage(file,false);
assert(strcmp(get_param(name,'CovEnable'),'off'));
assert(strcmp(get_param(name,'Dirty'),'on'));
close_system(name,0);
load_system(file);
assert(strcmp(get_param(name,'CovEnable'),'on'));
assert(getSimulinkBlockHandle([name '/ManualEdit']) == -1);
setHarnessCoverage(file,false);
close_system(name,0);
load_system(file);
assert(strcmp(get_param(name,'CovEnable'),'off'));
end

function removeModel(name,root)
if bdIsLoaded(name), close_system(name,0); end
rmdir(root,'s');
end
