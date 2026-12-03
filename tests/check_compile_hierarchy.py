"""Static regression check for deep Model Reference hierarchy diagnostics."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
source = (root / 'BusHarnessApp.m').read_text(encoding='utf-8')
helper = (root / 'compileHierarchySnapshot.m').read_text(encoding='utf-8')
assert 'runHierarchy = compileHierarchySnapshot(harness);' in source
assert 'logModelReferenceHierarchy(runHierarchy);' in source
assert source.index('runHierarchy = compileHierarchySnapshot(harness);') < source.index('runTestManagerWithDiagnostics(tc,file)')
assert "find_mdlrefs(name" in helper
assert "'AllLevels',true" in helper
assert "'IncludeProtectedModels',true" in helper
assert "'KeepModelsLoaded',false" in helper
assert "snapshot.Models = [string(name);unique(refs,'stable')];" in helper
assert 'snapshot.Blocks = blocks;' in helper
assert "' (compile not independently verified)'" in source
assert "' Model Reference block(s)'" in source
assert "' model(s) | compile count: unreported'" in source
assert 'runConfirmedCompileCount = str2double(numericCount{1});' in source
assert 'get_param(name' not in helper and "'compile'" not in helper
assert 'Compile observed: ' not in source
print('PASS: deep reference hierarchy, separate verified compile count and top status')
