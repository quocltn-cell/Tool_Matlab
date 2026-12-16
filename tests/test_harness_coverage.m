function test_harness_coverage()
% Requires Simulink and Simulink Coverage.
root = tempname;
mkdir(root);
[~,id] = fileparts(root);
name = matlab.lang.makeValidName(['coverage_' id]);
file = fullfile(root,[name '.slx']);
source = [name '_sut'];
sourceFile = fullfile(root,[source '.slx']);
new_system(name);
cleanup = onCleanup(@() removeModel(name,source,root)); %#ok<NASGU>
new_system(source);
set_param(source,'CovEnable','off');
save_system(source,sourceFile);
add_block('simulink/Ports & Subsystems/Model',[name '/Model Under Test'],'ModelName',source);
set_param(name,'CovModelRefEnable','off');
set_param(name,'CovEnable','off');
save_system(name,file);
close_system(name,0);
setHarnessCoverage(file,true,sourceFile);
assert(strcmp(get_param(source,'CovEnable'),'on'));
assert(strcmp(get_param(source,'Dirty'),'on'));
close_system(name,0);
load_system(file);
assert(strcmp(get_param(name,'CovEnable'),'on'));
assert(strcmp(get_param(name,'CovScope'),'EntireSystem'));
assert(strcmp(get_param(name,'CovModelRefEnable'),'on'));
set_param(source,'CovEnable','off');
setHarnessCoverage(file,true,sourceFile);
assert(strcmp(get_param(source,'CovEnable'),'on'));
add_block('built-in/Constant',[name '/ManualEdit']);
setHarnessCoverage(file,false);
assert(strcmp(get_param(name,'CovEnable'),'off'));
assert(strcmp(get_param(name,'Dirty'),'on'));
assert(strcmp(get_param(source,'CovEnable'),'off'));
close_system(name,0);
load_system(file);
assert(strcmp(get_param(name,'CovEnable'),'on'));
assert(getSimulinkBlockHandle([name '/ManualEdit']) == -1);
setHarnessCoverage(file,false);
close_system(name,0);
load_system(file);
assert(strcmp(get_param(name,'CovEnable'),'off'));

% Both models inherit the same base-workspace configuration.
key = [name '_shared'];
assert(~evalin('base',['exist(''' key ''',''var'')']));
shared = Simulink.ConfigSet;
set_param(shared,'CovEnable','off');
assignin('base',key,shared);
sharedCleanup = onCleanup(@() evalin('base',['clear ' key])); %#ok<NASGU>
for model = {name,source}
    ref = Simulink.ConfigSetRef;
    ref.Name = 'SharedReference';
    ref.SourceName = key;
    attachConfigSet(model{1},ref);
    setActiveConfigSet(model{1},ref.Name);
end
[~,h,~,m,notes] = setHarnessCoverage(file,true,sourceFile);
assert(strcmp(h,get_param(name,'CovEnable')));
assert(strcmp(m,get_param(source,'CovEnable')));
assert(strcmp(get_param(shared,'CovEnable'),'off'));
if strcmp(h,'off') || strcmp(m,'off')
    assert(any(contains(notes,"Test Manager")));
end
setHarnessCoverage(file,false,sourceFile);
assert(strcmp(get_param(name,'CovEnable'),'off'));
assert(strcmp(get_param(source,'CovEnable'),'off'));
assert(strcmp(get_param(shared,'CovEnable'),'off'));
assert(isa(getActiveConfigSet(source),'Simulink.ConfigSetRef'));
assert(isa(getActiveConfigSet(name),'Simulink.ConfigSetRef'));
close_system(name,0);
close_system(source,0);
end

function removeModel(name,source,root)
if bdIsLoaded(name), close_system(name,0); end
if bdIsLoaded(source), close_system(source,0); end
rmdir(root,'s');
end
