function snapshot = compileHierarchySnapshot(harness)
%COMPILEHIERARCHYSNAPSHOT List all model references without compiling them.
%   snapshot = compileHierarchySnapshot(harness) identifies the top model,
%   unique referenced models at ALL levels, and the Model block paths.
%
%   This is a dependency snapshot, NOT a measurement of compilation. In
%   particular, variant choices, Accelerator simulation targets and Fast
%   Restart can prevent all referenced models from compiling on a run.
%
%   Query only the TOP harness. Do not call compilation APIs or status APIs
%   on referenced models that belong to an initialized/compiled hierarchy.

snapshot = struct('Models',strings(0,1),'Blocks',strings(0,1), ...
    'Available',false,'Diagnostic','');
try
    name = char(string(harness));
    [~, base, ext] = fileparts(name);
    if ~isempty(ext)
        name = base;
    end
    if isempty(name)
        error('SimulinkTesting:NoHarness','Harness name is empty.');
    end
    % find_mdlrefs is an edit-time API. The defaults include all levels;
    % specify them explicitly for clarity and old MATLAB name/value syntax.
    [models, blocks] = find_mdlrefs(name, ...
        'AllLevels',true,'IncludeProtectedModels',true, ...
        'KeepModelsLoaded',false);
    models = reshape(string(models),[],1);
    blocks = reshape(string(blocks),[],1);
    models = models(strlength(strtrim(models)) > 0);
    blocks = unique(blocks(strlength(strtrim(blocks)) > 0),'stable');
    % Place the top harness first even though find_mdlrefs returns it last.
    refs = models(~strcmp(models,string(name)));
    snapshot.Models = [string(name);unique(refs,'stable')];
    snapshot.Blocks = blocks;
    snapshot.Available = true;
catch failure
    snapshot.Diagnostic = failure.message;
end
end
