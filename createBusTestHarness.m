function info = createBusTestHarness(model, harnessName, excelFile, outputFolder, commonFiles, existingHarness, checkCancel, preparedCases, beforeBuild, updateInterface)
%CREATEBUSTESTHARNESS Create a standalone simulation model around a Model block.
%   info = createBusTestHarness() opens a dialog for the model and Excel file.
%   info = createBusTestHarness(model, "", excelFile) imports Excel without the UI.
%   info = createBusTestHarness('Controller.slx') creates Controller_Harness.
%   info = createBusTestHarness('Controller.slx','Controller_Custom') sets the name.
%   Open the source project first to make its model and dictionary available.
%   Specify outputFolder as the fourth argument to save outside the current folder.
%   Pass common workbook paths as the fifth argument.
%   Pass an existing generated harness file as the sixth argument to reload it.
%   info.ToolVersion records the tool version used to generate the harness.

arguments
    model (1,1) string = ""
    harnessName (1,1) string = ""
    excelFile string = ""
    outputFolder (1,1) string = ""
    commonFiles string = ""
    existingHarness (1,1) string = ""
    checkCancel (1,1) function_handle = @() []
    preparedCases struct = struct([])
    beforeBuild (1,1) function_handle = @() []
    updateInterface (1,1) logical = false
end

toolVersion = simulinkTestingVersion();
if model == ""
    [model, excelFile] = selectHarnessFiles(toolVersion);
    if model == ""
        info = [];
        return
    end
end
cases = preparedCases;
if isempty(cases) && any(excelFile(:) ~= "")
    cases = readHarnessExcel(excelFile, commonFiles, strings(0,1), checkCancel);
end

checkCancel();

% A MAT-only Reload must NEVER load/compile/query the referenced model:
% it can already be part of the harness's Fast Restart compiled hierarchy.
if existingHarness ~= "" && ~updateInterface
    [~, sourceModelName] = fileparts(char(model));
    if isempty(sourceModelName)
        error('BusHarness:ModelName', 'Cannot identify the referenced model name.');
    end
    info = reloadSignalEditor(sourceModelName, existingHarness, cases, excelFile, toolVersion, checkCancel);
    return
end
model = get_param(load_system(char(model)), 'Name');
if outputFolder == ""
    outputFolder = string(pwd);
end
if ~isfolder(outputFolder)
    error('BusHarness:OutputFolder', 'Output folder does not exist: %s', char(outputFolder));
end
[found, folderInfo] = fileattrib(char(outputFolder));
if ~found
    error('BusHarness:OutputFolder', 'Cannot resolve output folder: %s', char(outputFolder));
end
outputFolder = folderInfo.Name;
if harnessName == ""
    base = [model '_Harness'];
    suffix = '';
    index = 1;
    while true
        harness = [base(1:min(end, namelengthmax-numel(suffix))) suffix];
        if ~harnessNameTaken(harness, outputFolder) && ~strcmp(harness, model)
            break
        end
        index = index + 1;
        suffix = sprintf('_%d', index);
    end
else
    harness = char(harnessName);
    if ~isvarname(harness) || strcmp(harness, model)
        error('BusHarness:InvalidName', 'Choose a valid harness name distinct from the source model.');
    end
end
harnessFile = fullfile(outputFolder, [harness '.slx']);
matName = [harness '_Inputs.mat'];
matFile = fullfile(outputFolder, matName);

backup = '';
existingWires = struct('Key',{},'Destination',{});
editorPosition = [];
assessmentPosition = [];
oldActualSources = [];
if updateInterface
    [found, target] = fileattrib(char(existingHarness));
    if ~found, error('BusHarness:MissingHarness','Build Harness first.'); end
    harnessFile = target.Name;
    [outputFolder,harness,harnessExt] = fileparts(harnessFile);
    matName = [harness '_Inputs.mat'];
    matFile = fullfile(outputFolder,matName);
    load_system(harnessFile);
    cut = [harness '/Model Under Test'];
    if ~strcmpi(get_param(harness,'FileName'),harnessFile) || ~strcmp(get_param(cut,'ModelName'),model)
        error('BusHarness:WrongHarness','The open harness does not match the selected model and file.');
    end
    if ~strcmp(get_param(harness,'SimulationStatus'),'stopped') || strcmp(get_param(harness,'Dirty'),'on')
        error('BusHarness:SaveHarness','Stop simulation and save your harness edits before updating testcase connections.');
    end
end

created = false;
wroteMat = false;
try
    % Resolve model-dependent Excel data before creating or replacing the harness.
    sourceStep = resolveHarnessSampleTime(model);
    checkCancel();

    dictionaryName = get_param(model, 'DataDictionary');
    dictionary = [];
    designData = [];
    if ~isempty(dictionaryName)
        dictionary = Simulink.data.dictionary.open(dictionaryName);
        designData = getSection(dictionary, 'Design Data');
    end
    [inputs, outputs] = inspectSourceModel(model, designData);
    checkCancel();
    inputNames = reshape(string({inputs.Name}), [], 1);
    inputTypes = reshape(string({inputs.Type}), [], 1);
    outputNames = reshape(string({outputs.Name}), [], 1);
    outputTypes = reshape(string({outputs.Type}), [], 1);
    inputBus = startsWith(inputTypes, "Bus:");
    outputBus = startsWith(outputTypes, "Bus:");
    runnable = reshape([inputs.Runnable], [], 1);
    feedbackOutputs = matchFeedbackOutputs(inputs, outputs);
    feedback = feedbackOutputs ~= 0;
    busInputs = find(inputBus & ~feedback);
    dataInputs = find(~inputBus & ~runnable & ~feedback);
    if any(feedback)
        % Include unambiguous bus aliases used by existing Excel workbooks.
        feedbackNames = [reshape(string({inputs(feedback).PortName}),[],1); inputNames(feedback); ...
            strtrim(extractAfter(inputTypes(feedback & inputBus), "Bus:"))];
        externalNames = [reshape(string({inputs(~feedback).PortName}),[],1); inputNames(~feedback); ...
            strtrim(extractAfter(inputTypes(~feedback & inputBus), "Bus:"))];
        feedbackNames = setdiff(feedbackNames, externalNames);
        cases = omitFeedbackInputs(cases, feedbackNames);
    end

    editorPath = '';
    editorOutputs = [];
    expectedNames = strings(0,1);
    expectedTypes = strings(0,1);
    scenarioLabels = strings(0,1);
    expectedModelPorts = [];
    verifyRules = [];
    comparisonNames = strings(0,1);
    eventNames = strings(0,1);
    verifyCount = 0;
    if ~isempty(cases)
        [scenarioData, scenarioLabels, scenarioNames, expectedNames, expectedTypes, ...
            expectedModelPorts, verifyRules, comparisonNames, eventNames] = ...
            buildExcelScenarios(cases, inputs, outputs, busInputs, dictionary, designData, sourceStep, checkCancel);
    else
        scenarioNames = matlab.lang.makeUniqueStrings(cellstr(inputNames(busInputs)));
        Scenario = Simulink.SimulationData.Dataset;
        for k = 1:numel(busInputs)
            input = inputs(busInputs(k));
            [bus, ground] = busGround(input, dictionary, designData);
            values = busTimeseries(ground, bus, designData, input.Block, [0; 1]);
            Scenario = addElement(Scenario, values, scenarioNames{k});
        end
        scenarioData = struct('Scenario', Scenario);
        if ~isempty(busInputs)
            scenarioLabels = "Scenario";
        end
    end
    checkCancel();
    % Simulink requires this fixed-point option to match across a model reference.
    useDivisionForNetSlope = get_param(model, 'UseDivisionForNetSlopeComputation');
    beforeBuild();
    if updateInterface
        backup = tempname(outputFolder);
        mkdir(backup);
        copyfile(harnessFile,backup);
        if isfile(matFile), copyfile(matFile,backup); end
        editStarted = true;
        connections = get_param(cut,'PortConnectivity');
        Simulink.ModelReference.refresh(cut);
        verifyExistingConnections(connections,get_param(cut,'PortConnectivity'));
        [existingWires,editorPosition,assessmentPosition,oldActualSources] = ...
            inspectHarnessConnections(harness,matFile,outputs);
        for block = ["Test Assessment","Signal Editor"]
            path = [harness '/' char(block)];
            if getSimulinkBlockHandle(path) >= 0
                handles = get_param(path,'PortHandles');
                for port = reshape(handles.Inport,1,[])
                    line = get_param(port,'Line');
                    if line ~= -1
                        src = get_param(line,'SrcPortHandle');
                        if src > 0, delete_line(harness,src,port); end
                    end
                end
                for port = reshape(handles.Outport,1,[])
                    line = get_param(port,'Line');
                    if line ~= -1, delete_line(line); end
                end
                delete_block(path);
            end
        end
    else
        if harnessNameTaken(harness, outputFolder)
            error('BusHarness:NameConflict', 'A model or input file for "%s" already exists.', harness);
        end
        if bdIsLoaded(harness)
            error('BusHarness:LoadedNameConflict', ...
                'Close the loaded model "%s" before Build Harness.', harness);
        end
        new_system(harness, 'Model');
        created = true;
        set_param(harness, 'UseDivisionForNetSlopeComputation', useDivisionForNetSlope);
        set_param(harness, 'SolverType', 'Fixed-step', 'Solver', 'FixedStepDiscrete', ...
            'FixedStep', num2str(sourceStep,17));
        if ~isempty(dictionaryName)
            set_param(harness, 'DataDictionary', dictionaryName);
        end
        cut = add_block('simulink/Ports & Subsystems/Model', [harness '/Model Under Test'], ...
            'ModelName', model, 'Position', [385 100 565 260]);
        if any(feedback)
            % Persist feedback aliases on the Model block for MAT-only reload.
            set_param(cut, 'UserData', struct('FeedbackInputNames',feedbackNames), ...
                'UserDataPersistent', 'on');
        end
    end
    ports = get_param(cut, 'PortHandles');
    if numel(ports.Inport) ~= numel(inputs) || numel(ports.Outport) ~= numel(outputs)
        error('BusHarness:PortMapping', ...
            'Root data/function-call ports do not match the Model block interface.');
    end
    comparisonTypes = repmat("uint8",numel(comparisonNames),1);
    eventTypes = repmat("double",numel(eventNames),1);
    editorTypes = [inputTypes(busInputs); expectedTypes(:); comparisonTypes; eventTypes];
    assessment = [harness '/Test Assessment'];
    if ~updateInterface
        set_param(harness, 'Description', char("Generated by createBusTestHarness v" + toolVersion));
    end
    if isempty(editorTypes) && ~isempty(existingWires)
        error('BusHarness:ConnectedSignal','The existing Signal Editor has connections but the updated interface has no signals.');
    end
    if ~isempty(editorTypes)
        wroteMat = true;
        save(matFile, '-struct', 'scenarioData');
        editor = add_block('simulink/Sources/Signal Editor', [harness '/Signal Editor'], ...
            'Position', [65 100 220 100+max(55, 25*numel(editorTypes))]);
        if ~isempty(editorPosition), set_param(editor,'Position',editorPosition); end
        editorPath = getfullname(editor);
        set_param(editor, 'Filename', matFile);
        % Rebase the MAT path when this harness is loaded from another folder.
        if ~updateInterface || isempty(get_param(harness,'PostLoadFcn'))
        set_param(harness, 'PostLoadFcn', sprintf([ ...
            'set_param(''%s/Signal Editor'', ''Filename'', ' ...
            'fullfile(fileparts(get_param(''%s'', ''FileName'')), ''%s''));'], harness, harness, matName));
        end
        set_param(editor, 'ActiveScenario', char(scenarioLabels(1)));
        if isfield(get_param(editor, 'DialogParameters'), 'SignalPropertySource')
            set_param(editor, 'SignalPropertySource', 'Dialog parameters');
        end
        set_param(editor, 'ApplySigPropsToAllScenarios', 'on');
        for k = 1:numel(editorTypes)
            set_param(editor, 'ActiveSignal', scenarioNames{k});
            if startsWith(editorTypes(k), "Bus:")
                set_param(editor, 'IsBus', 'on');
                set_param(editor, 'OutputBusObjectStr', char(editorTypes(k)));
            else
                set_param(editor, 'IsBus', 'off');
            end
            if ~isempty(cases)
                set_param(editor, 'Interpolate', 'off', 'OutputAfterFinalValue', 'Holding final value');
            end
        end
        editorPorts = get_param(editor, 'PortHandles');
        editorOutputs = editorPorts.Outport;
        if numel(editorOutputs) ~= numel(editorTypes)
            error('BusHarness:EditorMapping', 'Signal Editor port count does not match the scenario buses.');
        end
        if updateInterface
            keys = editorSignalKeys(scenarioData.(char(scenarioLabels(1))));
            for wire = existingWires
                idx = find(keys == wire.Key);
                if numel(idx) ~= 1
                    error('BusHarness:ConnectedSignal','Cannot remove Signal Editor signal "%s": it is wired to %s.', ...
                        wire.Key,get_param(wire.Destination,'Parent'));
                end
                add_line(harness,editorOutputs(idx),wire.Destination,'autorouting','on');
            end
        end
        for k = 1:numel(busInputs)
            if updateInterface && get_param(ports.Inport(busInputs(k)),'Line') ~= -1, continue; end
            add_line(harness, editorPorts.Outport(k), ports.Inport(busInputs(k)), 'autorouting', 'on');
        end
    end

    add_block('sltestlib/Test Assessment', assessment, ...
        'Position', [810 100 975 100+max(55, 25*(nnz(outputBus)+numel(expectedNames)))]);
    if ~isempty(assessmentPosition), set_param(assessment,'Position',assessmentPosition); end
    actualSources = ports.Outport;
    adapt = reshape([outputs.Adapt], [], 1);
    if updateInterface
        keep = oldActualSources > 0;
        actualSources(keep) = oldActualSources(keep);
        adapt(keep) = false;
    end
    symbols = connectAssessmentInputs(harness, assessment, actualSources, outputTypes, ...
        outputBus, adapt, outputNames);

    expectedSymbols = strings(0,1);
    if ~isempty(expectedNames)
        expectedPorts = editorOutputs(numel(busInputs)+(1:numel(expectedNames)));
        expectedSymbols = connectAssessmentInputs(harness, assessment, expectedPorts, expectedTypes, ...
            true(numel(expectedPorts),1), false(numel(expectedPorts),1), expectedNames);
    end

    comparisonSymbols = strings(0,1);
    if ~isempty(comparisonNames)
        comparisonPorts = editorOutputs(numel(busInputs)+numel(expectedNames)+(1:numel(comparisonNames)));
        comparisonSymbols = connectAssessmentInputs(harness, assessment, comparisonPorts, ...
            comparisonTypes, true(numel(comparisonPorts),1), false(numel(comparisonPorts),1), comparisonNames);
    end
    if ~isempty(verifyRules)
        eventPorts = editorOutputs(numel(busInputs)+numel(expectedNames)+numel(comparisonNames)+(1:numel(eventNames)));
        eventSymbols = connectAssessmentInputs(harness, assessment, eventPorts, ...
            eventTypes, true(numel(eventPorts),1), false(numel(eventPorts),1), eventNames);
        period = verifySampleTime(cases, inputs(runnable));
        checkMode = getSimulinkBlockHandle([harness '/Verification Mode']);
        if checkMode < 0
        checkMode = add_block('simulink/Sources/Constant',[harness '/Verification Mode'], ...
            'Position',[660 55 705 85],'Value','0');
        end
        set_param(checkMode,'UserData',period,'UserDataPersistent','on');
        checkModePorts = get_param(checkMode,'PortHandles');
        checkModeSymbol = connectAssessmentInputs(harness, assessment, checkModePorts.Outport, ...
            "double", true, false, "IntegrationMode");
        tolerancePath = [harness '/Absolute Tolerance'];
        toleranceBlock = getSimulinkBlockHandle(tolerancePath);
        if toleranceBlock < 0
            toleranceBlock = add_block('simulink/Sources/Constant',tolerancePath, ...
                'Position',[660 12 705 40],'Value','0','Tag','BusHarnessAbsTolerance');
        elseif ~strcmp(get_param(toleranceBlock,'Tag'),'BusHarnessAbsTolerance')
            error('BusHarness:ToleranceBlock','The block "%s" already exists. Rename it before updating.',tolerancePath);
        end
        floatingPaths = strings(0,1);
        for rule = verifyRules([verifyRules.Floating])
            bus = expectedNames(expectedModelPorts == rule.Port);
            floatingPaths(end+1,1) = bus + "." + rule.Signal; %#ok<AGROW>
        end
        set_param(toleranceBlock,'UserData',floatingPaths,'UserDataPersistent','on');
        tolerancePorts = get_param(toleranceBlock,'PortHandles');
        toleranceSymbol = connectAssessmentInputs(harness,assessment,tolerancePorts.Outport, ...
            "double",true,false,"AbsoluteTolerance");
        configureOutputVerifies(assessment, verifyRules, find(outputBus), symbols, ...
            expectedModelPorts, expectedSymbols, comparisonSymbols, eventSymbols, ...
            checkModeSymbol, toleranceSymbol, period);
        verifyCount = numel(verifyRules);
    end

    sourceY = 180 + max(55, 25*numel(editorTypes));
    missing = true(size(inputs));
    if updateInterface
        for k = 1:numel(inputs), missing(k) = get_param(ports.Inport(k),'Line') == -1; end
    end
    if updateInterface
        for k = reshape(find(runnable & missing(:)),1,[])
            rate = inputs(k).Rate;
            for peer = reshape(find(runnable & ~missing(:)),1,[])
                other = inputs(peer).Rate;
                if rate(1) ~= other(1) || sum(rate(2:end)) ~= sum(other(2:end)), continue; end
                line = get_param(ports.Inport(peer),'Line');
                src = get_param(line,'SrcPortHandle');
                delete_line(harness,src,ports.Inport(peer));
                sourceY = splitRunnableCalls(harness,src,ports.Inport([peer k]),k,sourceY);
                missing(k) = false;
                break
            end
        end
    end
    sourceY = connectRunnables(harness, ports.Inport, inputs, find(runnable & missing(:)), sourceY);
    for k = reshape(dataInputs(missing(dataInputs)), 1, [])
        ground = add_block('simulink/Sources/Ground', sprintf('%s/Ground_%d', harness, k), ...
            'MakeNameUnique','on', 'Position', [175 sourceY 205 sourceY+25]);
        groundPorts = get_param(ground, 'PortHandles');
        add_line(harness, groundPorts.Outport, ports.Inport(k), 'autorouting', 'on');
        sourceY = sourceY + 45;
    end

    for k = reshape(find(feedback & missing(:)),1,[])
        checkCancel();
        delay = add_block('simulink/Discrete/Unit Delay', ...
            sprintf('%s/FeedbackDelay_%d', harness, k), ...
            'MakeNameUnique','on','Orientation', 'left', 'Position', [445 sourceY 495 sourceY+30], ...
            'SampleTime', '-1', 'InitialCondition', '0');
        delayPorts = get_param(delay, 'PortHandles');
        add_line(harness, ports.Outport(feedbackOutputs(k)), delayPorts.Inport, 'autorouting', 'on');
        add_line(harness, delayPorts.Outport, ports.Inport(k), 'autorouting', 'on');
        sourceY = sourceY + 50;
    end

    if ~isempty(cases)
        allRows = vertcat(cases.Rows);
        finalTime = max([allRows.Time, [cases.DurationMs] / 1000]);
        stopTime = str2double(get_param(harness, 'StopTime'));
        if isfinite(stopTime) && finalTime > stopTime
            set_param(harness, 'StopTime', num2str(finalTime, 17));
        end
    end
    checkCancel();
    set_param(harness, 'SimulationCommand', 'update');
    checkCancel();
    save_system(harness, harnessFile);
catch failure
    if updateInterface && exist('editStarted','var')
        try
            close_system(harness,0);
            copyfile(fullfile(backup,[harness harnessExt]),harnessFile,'f');
            if isfile(fullfile(backup,matName))
                copyfile(fullfile(backup,matName),matFile,'f');
            elseif isfile(matFile)
                delete(matFile);
            end
            load_system(harnessFile);
            rmdir(backup,'s');
        catch restoreFailure
            failure = addCause(failure,MException('BusHarness:Restore','Backup in %s. %s',backup,restoreFailure.message));
        end
        rethrow(failure);
    end
    if created
        try
            close_system(harness, 0);
        catch cleanupFailure
            failure = addCause(failure, cleanupFailure);
        end
    end
    if wroteMat
        removeReloadBackup(matFile);
    end
    rethrow(failure);
end
if ~isempty(backup), rmdir(backup,'s'); end
open_system(harness);

if isempty(editorTypes)
    matFile = '';
end
inputPorts = (1:numel(inputs)).';
runnableRates = reshape({inputs(runnable).Rate}, [], 1);
info = struct('ToolVersion', toolVersion, 'Harness', harness, 'HarnessFile', harnessFile, ...
    'ScenarioFile', matFile, 'SignalEditor', editorPath, 'TestAssessment', assessment, ...
    'ExcelFile', excelFile, 'Scenarios', scenarioLabels, 'VerifyCount', verifyCount, ...
    'ExpectedOutputs', table(expectedNames(:), expectedSymbols(:), expectedTypes(:), ...
        'VariableNames', {'Signal','Symbol','DataType'}), ...
    'Inputs', table(inputPorts, inputNames, inputTypes, ...
        'VariableNames', {'ModelPort','Signal','DataType'}), ...
    'Runnables', table(find(runnable), inputNames(runnable), runnableRates, ...
        'VariableNames', {'ModelPort','Signal','SampleTime'}), ...
    'BusOutputs', table(find(outputBus), symbols(:), outputTypes(outputBus), ...
        'VariableNames', {'ModelPort','Symbol','DataType'}));
end

function verifyExistingConnections(before,after)
% A refresh may add ports, but must preserve every connected endpoint.
for k = 1:numel(before)
    old = before(k);
    if isempty(old.DstBlock) && (isempty(old.SrcBlock) || all(old.SrcBlock == -1)), continue; end
    candidates = after(strcmp({after.Type},old.Type));
    matched = false;
    for n = 1:numel(candidates)
        new = candidates(n);
        matched = isequal(old.SrcBlock,new.SrcBlock) && isequal(old.SrcPort,new.SrcPort) && ...
            isequal(old.DstBlock,new.DstBlock) && isequal(old.DstPort,new.DstPort);
        if matched, break; end
    end
    if ~matched
        error('BusHarness:ConnectedPort','Model interface refresh would disconnect an existing wire at port %s.',old.Type);
    end
end
end

function keys = editorSignalKeys(dataset)
keys = reshape(string(getElementNames(dataset)),[],1);
[comparisons,events] = outputComparisonSignals(dataset);
for item = [comparisons,events]
    keys(item.Index) = "#" + string(item.IsEventTime) + "/" + item.Bus + "/" + item.Signal;
end
end

function [wires,editorPos,assessmentPos,sources] = inspectHarnessConnections(harness,matFile,outputs)
wires = struct('Key',{},'Destination',{});
editorPos = [];
assessmentPos = [];
sources = zeros(numel(outputs),1);
assessment = [harness '/Test Assessment'];
editor = [harness '/Signal Editor'];
if getSimulinkBlockHandle(assessment) >= 0
    assessmentPos = get_param(assessment,'Position');
    ports = get_param(assessment,'PortHandles');
    for port = reshape(ports.Outport,1,[])
        if get_param(port,'Line') ~= -1
            error('BusHarness:CustomAssessment','Test Assessment has a manually connected output. Disconnect it before updating.');
        end
    end
    % Preserve actual output taps, including intermediate conversion blocks.
    modelPorts = get_param([harness '/Model Under Test'],'PortHandles');
    for port = reshape(ports.Inport,1,[])
        line = get_param(port,'Line');
        if line == -1, continue; end
        src = get_param(line,'SrcPortHandle');
        block = get_param(src,'Parent');
        if strcmp(block,editor) || strcmp(block,[harness '/Verification Mode']) || ...
                strcmp(get_param(block,'Tag'),'BusHarnessAbsTolerance'), continue; end
        actual = src;
        if strcmp(get_param(block,'BlockType'),'SignalConversion')
            conversion = get_param(block,'PortHandles');
            upstream = get_param(conversion.Inport,'Line');
            if upstream ~= -1, actual = get_param(upstream,'SrcPortHandle'); end
        end
        index = find(modelPorts.Outport == actual);
        if numel(index) ~= 1 || ~startsWith(outputs(index).Type,"Bus:") || sources(index) ~= 0
            error('BusHarness:CustomAssessment','Cannot safely remap the Test Assessment input fed by "%s".',block);
        end
        sources(index) = src;
    end
end
if getSimulinkBlockHandle(editor) < 0, return; end
editorPos = get_param(editor,'Position');
name = get_param(editor,'ActiveScenario');
stored = load(matFile,name);
keys = editorSignalKeys(stored.(name));
ports = get_param(editor,'PortHandles');
if numel(keys) ~= numel(ports.Outport)
    error('BusHarness:EditorMapping','Existing Signal Editor ports do not match its MAT file.');
end
for k = 1:numel(keys)
    line = get_param(ports.Outport(k),'Line');
    if line == -1, continue; end
    for dest = reshape(get_param(line,'DstPortHandle'),1,[])
        if dest > 0 && ~strcmp(get_param(dest,'Parent'),assessment)
            wires(end+1) = struct('Key',keys(k),'Destination',dest); %#ok<AGROW>
        end
    end
end
end

function removeReloadBackup(file)
if isfile(file)
    try
        delete(file);
    catch failure
        warning('BusHarness:ReloadBackupCleanup', '%s', failure.message);
    end
end
end

function outputIndices = matchFeedbackOutputs(inputs, outputs)
outputIndices = zeros(numel(inputs),1);
names = string({outputs.PortName});
for k = 1:numel(inputs)
    name = inputs(k).PortName;
    if inputs(k).Runnable || ~endsWith(name, "_inp") || strlength(name) <= 4
        continue
    end
    outputName = extractBefore(name, strlength(name)-3);
    matches = find(names == outputName);
    if numel(matches) > 1
        error('BusHarness:FeedbackPort', 'Input "%s" matches multiple output ports named "%s".', ...
            char(name), char(outputName));
    end
    if isscalar(matches)
        outputIndices(k) = matches;
    end
end
end

function cases = omitFeedbackInputs(cases, names)
for k = 1:numel(cases)
    rows = cases(k).Rows;
    if isempty(rows), continue; end
    omitted = [rows.Type] == "I" & ismember([rows.Bus], names);
    cases(k).Rows = rows(~omitted);
end
end

function info = reloadSignalEditor(model, harnessFile, cases, excelFile, toolVersion, checkCancel)
if isempty(cases) || ~isfile(harnessFile)
    error('BusHarness:Reload', 'Reload requires test cases and an existing harness file.');
end
[found, attributes] = fileattrib(char(harnessFile));
if ~found
    error('BusHarness:Reload', 'Cannot resolve the existing harness file.');
end
harnessFile = attributes.Name;
[folder, harness] = fileparts(harnessFile);
if bdIsLoaded(harness)
    % This operation only updates the Signal Editor MAT file. An unsaved
    % model is not a reason to reject a data-only update, and we never save
    % or modify the loaded harness to perform this operation.
    if ~strcmpi(get_param(harness, 'FileName'), harnessFile)
        error('BusHarness:Reload', ...
            'A different model with the harness name is loaded. Close it and retry.');
    end
    % Fast Restart can leave the model 'initialized' or 'compiled' between simulations.
    % MAT-only Value/Time updates are permitted in those states; changing
    % a block parameter or the model is deliberately NOT attempted here.
    % Other states, including paused and running, are not safe to update.
    simStatus = char(get_param(harness, 'SimulationStatus'));
    if ~any(strcmpi(simStatus, {'stopped','initialized','compiled'}))
        error('BusHarness:ReloadBusy', ...
            ['Harness "%s" has SimulationStatus="%s". ' ...
             'Finish the active simulation before Reload Testcase. ' ...
             'A compiled/initialized Fast Restart session does not need to be disabled.'], ...
            harness, simStatus);
    end
end
load_system(harnessFile);
% Recheck after load_system in case another callback changed the state.
reloadStatus = char(get_param(harness, 'SimulationStatus'));
if ~any(strcmpi(reloadStatus, {'stopped','initialized','compiled'}))
    error('BusHarness:ReloadBusy', ...
        'Harness "%s" is "%s". Stop the active simulation before Reload Testcase.', ...
        harness, reloadStatus);
end
cut = [harness '/Model Under Test'];
editor = [harness '/Signal Editor'];
if getSimulinkBlockHandle(cut) < 0 || getSimulinkBlockHandle(editor) < 0 || ...
        ~strcmp(get_param(cut, 'ModelName'), model)
    error('BusHarness:Reload', 'The harness must have a Signal Editor and reference the selected model.');
end

% Build MAT changes from its existing Dataset schema, not from the compiled
% referenced model. inspectSourceModel() calls feval(model, ..., 'compile')
% and is only legal in the structural Build Harness path.
oldScenario = get_param(editor, 'ActiveScenario');
matFile = fullfile(folder, [harness '_Inputs.mat']);
if ~isfile(matFile)
    error('BusHarness:Reload', 'The harness Signal Editor MAT file is missing: %s', matFile);
end
previous = load(matFile, oldScenario);
if ~isfield(previous, oldScenario)
    error('BusHarness:Reload', 'The saved Signal Editor scenario "%s" is missing.', oldScenario);
end
metadata = get_param(cut, 'UserData');
if isstruct(metadata) && isscalar(metadata) && isfield(metadata, 'FeedbackInputNames')
    cases = omitFeedbackInputs(cases, metadata.FeedbackInputNames);
end
[scenarioData, labels] = rebuildExistingMatScenarios(cases, matFile, previous.(oldScenario), ...
    str2double(get_param(harness, 'FixedStep')), checkCancel);
% Upsert selected Excel test cases by Signal Editor scenario name.
% Keep every unselected existing scenario untouched. A selected existing
% scenario is replaced with new Excel data; a selected new scenario is added.
% Preserve the original scenario ordering and append only new names.
previousVariables = whos('-file', matFile);
previousScenarioNames = reshape(string({previousVariables(strcmp({previousVariables.class}, ...
    'Simulink.SimulationData.Dataset')).name}), [], 1);
selectedScenarioNames = labels(:);
% Compare new values against the existing MAT before touching the original.
% Time/value changes are allowed; datatype, signal dimensions and port/bus
% layout changes require a harness rebuild (and potentially recompilation).
compatibility = validateScenarioUpdate(string(matFile), scenarioData);
for k = 1:numel(previousScenarioNames)
    checkCancel();
    name = char(previousScenarioNames(k));
    if ~ismember(string(name), selectedScenarioNames)
        stored = load(matFile, name);
        scenarioData.(name) = stored.(name);
    end
end
labels = [previousScenarioNames; selectedScenarioNames(~ismember(selectedScenarioNames, previousScenarioNames))];
active = oldScenario;
if ~any(labels == string(active))
    active = char(labels(1));
end

% Stage and validate the full MAT contents before replacing the live file.
% The harness block Filename remains unchanged for both FR on and off.
staged = [tempname(folder) '.mat'];
cleanup = onCleanup(@() removeReloadBackup(staged)); %#ok<NASGU>
save(staged, '-struct', 'scenarioData');
checkSaved = whos('-file', staged);
savedMask = strcmp({checkSaved.class}, 'Simulink.SimulationData.Dataset');
savedNames = string({checkSaved(savedMask).name});
if ~all(ismember(labels, savedNames))
    error('BusHarness:StagedMAT', 'Staged MAT is missing one or more scenarios. Original MAT was not changed.');
end
checkCancel();
matBackup = [tempname(folder) '.mat'];
backupReloadFile(matFile, matBackup);
try
    % Do not change Filename, ActiveScenario or other block/model parameters.
    % set_param during Fast Restart may fail or invalidate the initialized
    % model. Refreshing the MAT cache for the next simulation depends on
    % Signal Editor/Test Manager runtime; writing a file alone cannot
    % guarantee compiled-state reuse or an in-memory cache refresh.
    backupReloadFile(staged, matFile);
    checkWritten = whos('-file', matFile);
    writtenMask = strcmp({checkWritten.class}, 'Simulink.SimulationData.Dataset');
    writtenNames = string({checkWritten(writtenMask).name});
    if ~all(ismember(labels, writtenNames))
        error('BusHarness:MATVerification', 'Updated MAT is missing scenarios after writing.');
    end
    % Verify actual scenario values, not only variable names. A successful
    % disk check does NOT prove the initialized Signal Editor cache reloaded.
    for scenarioIndex = 1:numel(selectedScenarioNames)
        scenarioName = char(selectedScenarioNames(scenarioIndex));
        written = load(matFile, scenarioName);
        if ~isfield(written, scenarioName) || ...
                ~isequaln(written.(scenarioName), scenarioData.(scenarioName))
            error('BusHarness:MATVerification', ...
                'MAT verification failed for scenario "%s". The previous MAT will be restored.', ...
                scenarioName);
        end
    end
catch failure
    try
        backupReloadFile(matBackup, matFile);
    catch restoreFailure
        failure = addCause(failure, restoreFailure);
    end
    removeReloadBackup(matBackup);
    rethrow(failure);
end
removeReloadBackup(matBackup);
info = struct('ToolVersion', toolVersion, 'Harness', harness, 'HarnessFile', harnessFile, ...
    'ScenarioFile', matFile, 'SignalEditor', editor, 'ExcelFile', excelFile, ...
    'Scenarios', labels, 'ExpectedOutputs', [], ...
    'SmartRestartCompatible', compatibility.Compatible, ...
    'MatFileVerified', true, ...
    'SignalEditorCacheVerified', false, ...
    'SimulationStatusAtReload', string(reloadStatus), ...
    'AddedScenarios', compatibility.Added, 'UpdatedScenarios', compatibility.Updated);
end

function [updates, labels] = rebuildExistingMatScenarios(cases, matFile, template, fixedStep, checkCancel)
%REBUILDEXISTINGMATSCENARIOS Pure MAT/Excel data path: no model compilation.
% The saved Dataset is the authoritative port/bus schema for MAT-only reload.
% An unknown or ambiguous port/leaf is a structural change; reject it before
% overwriting the original file rather than touching the compiled hierarchy.
labels = harnessScenarioNames(string({cases.Name}));
updates = struct;
for c = 1:numel(cases)
    checkCancel();
    name = char(labels(c));
    saved = load(matFile, name);
    if ~isfield(saved, name)
        error('BusHarness:NewScenario', ...
            'Testcase "%s" does not exist in the MAT file. Use Load Testcase to Harness.', name);
    end
    dataset = saved.(name);
    if ~isa(dataset, 'Simulink.SimulationData.Dataset') || ...
            ~isequal(string(getElementNames(dataset)), string(getElementNames(template)))
        error('BusHarness:InterfaceChanged', ...
            'Testcase "%s" has a different Dataset interface. Use Load Testcase to Harness.', name);
    end
    portNames = string(getElementNames(dataset));
    rows = cases(c).Rows;
    [tracks, events] = outputComparisonSignals(dataset);
    tracks = [tracks, events];
    trackRows = false(numel(rows),numel(tracks));
    for r = 1:numel(rows)
        row = rows(r);
        [portIndex, leafPath] = findMatLeaf(dataset, portNames, row);
        if row.Type == "O"
            trackIndex = find(string({tracks.Bus}) == portNames(portIndex) & ...
                string({tracks.Signal}) == leafPath);
            if ~isempty(trackIndex)
                trackRows(r,trackIndex) = true;
            elseif outputMode(row) ~= 1
                error('BusHarness:OutputComparisonRebuild', ...
                    'Excel row %d: this output needs a comparison input. Use Load Testcase to Harness.', row.Row);
            end
        end
        element = getElement(dataset, portIndex);
        if isa(element, 'Simulink.SimulationData.Signal')
            element.Values = replaceMatLeaf(element.Values, leafPath, row, cases(c), fixedStep);
        else
            element = replaceMatLeaf(element, leafPath, row, cases(c), fixedStep);
        end
        dataset = setElement(dataset, portIndex, element, char(portNames(portIndex)));
    end
    windows = integrationWindowTimeline(cases(c), fixedStep);
    for j = 1:numel(tracks)
        track = tracks(j);
        windowTimes = [];
        if track.IsWindow, windowTimes = windows; end
        values = comparisonTrack(rows(trackRows(:,j)), cases(c).DurationMs, ...
            track.Bus, track.Signal, track.IsEventTime, windowTimes);
        element = getElement(dataset,track.Index);
        if isa(element,'Simulink.SimulationData.Signal')
            element.Values = values;
        else
            element = values;
        end
        dataset = setElement(dataset,track.Index,element,char(portNames(track.Index)));
    end
    updates.(name) = dataset;
end
end

function [portIndex, leafPath] = findMatLeaf(dataset, names, row)
leafPath = string(row.Signal);
bus = string(row.Bus);
if startsWith(leafPath, bus + ".")
    leafPath = extractAfter(leafPath, bus + ".");
end
if leafPath == ""
    error('BusHarness:MATSignal', 'Excel row %d has an empty signal leaf.', row.Row);
end
isExpected = ~cellfun(@isempty, regexp(cellstr(names), '_Exp(?:_\d+)?$', 'once'));
possible = false(numel(names), 1);
for n = 1:numel(names)
    if (row.Type == "O") ~= isExpected(n)
        continue
    end
    root = getElement(dataset, n);
    if isa(root, 'Simulink.SimulationData.Signal')
        root = root.Values;
    end
    possible(n) = hasMatLeaf(root, split(leafPath, "."));
end
matches = find(possible);
if isempty(matches)
    error('BusHarness:MATSignal', ...
        'Excel row %d: signal "%s" (bus "%s") is not in the existing MAT interface. Use Load Testcase to Harness.', ...
        row.Row, char(row.Signal), char(bus));
end
% Prefer the expected bus name, but never guess if two ports match.
expectedName = bus;
if row.Type == "O", expectedName = bus + "_Exp"; end
preferred = matches(names(matches) == expectedName);
if numel(preferred) == 1
    portIndex = preferred;
elseif numel(matches) == 1
    portIndex = matches;
else
    error('BusHarness:MATSignalAmbiguous', ...
        'Excel row %d: signal "%s" belongs to multiple MAT ports (%s). Use Load Testcase to Harness.', ...
        row.Row, char(row.Signal), char(strjoin(names(matches), ', ')));
end
end

function tf = hasMatLeaf(root, path)
tf = false;
for j = 1:numel(path)
    key = char(path(j));
    if ~isstruct(root) || ~isscalar(root) || ~isfield(root,key)
        return
    end
    root = root.(key);
end
tf = isa(root,'timeseries');
end

function value = replaceMatLeaf(value, path, row, testcase, fixedStep)
parts = split(path, ".");
key = char(parts(1));
if numel(parts) > 1
    value.(key) = replaceMatLeaf(value.(key), strjoin(parts(2:end), "."), row, testcase, fixedStep);
    return
end
ts = value.(key);
if ~isa(ts, 'timeseries')
    error('BusHarness:MATSignal', 'Excel row %d: "%s" is not an existing timeseries.', ...
        row.Row, char(path));
end
% Aggregate all Excel changes for this leaf, not just the currently visited
% row. This makes edited/removed time steps replace the previous waveform.
allRows = testcase.Rows;
matching = false(numel(allRows),1);
for i = 1:numel(allRows)
    candidate = allRows(i);
    candidatePath = string(candidate.Signal);
    if startsWith(candidatePath, string(candidate.Bus) + ".")
        candidatePath = extractAfter(candidatePath, string(candidate.Bus) + ".");
    end
    matching(i) = candidate.Type == row.Type && ...
        candidate.Bus == row.Bus && candidatePath == string(path);
end
changes = allRows(matching);
changeTimes = reshape([changes.Time], [], 1);
time = testcaseFormulaTimeline([0; changeTimes; double(testcase.DurationMs)/1000], ...
    changes, fixedStep);
if numel(time) == 1
    time(end+1,1) = time(1) + 1;
end
sample = getdatasamples(ts, 1);
if isvector(sample)
    data = repmat(reshape(sample,1,[]), numel(time), 1);
else
    data = repmat(sample, [ones(1,ndims(sample)), numel(time)]);
end
for i = 1:numel(changes)
    try
        [dynamicFormula, coefficient, clock] = testcaseTimeFormula(changes(i).Value);
        if dynamicFormula
            if changes(i).Type ~= "I"
                error('BusHarness:TimeFormulaInputOnly', ...
                    'Time formulas are supported only for input (I) signals.');
            end
            if ~isscalar(sample) || ~(isnumeric(sample) || islogical(sample))
                error('BusHarness:TimeFormulaType', ...
                    'Time formulas require a scalar numeric input signal.');
            end
            formulaValue = coefficient * time(find(time >= changes(i).Time,1):end);
            if strcmpi(clock, 'EnableTime')
                formulaValue = coefficient * ...
                    (time(find(time >= changes(i).Time,1):end) - changes(i).Time);
            end
            validateSignalValueRange(formulaValue, sample);
        else
            newValue = testcaseSignalValue(changes(i), sample);
            if numel(newValue) ~= 1 && numel(newValue) ~= numel(sample)
                error('BusHarness:ValueDimensions', ...
                    'Expected %d element(s), received %d.',numel(sample),numel(newValue));
            end
            current = sample;
            current(:) = newValue;
        end
    catch failure
        throw(addCause(MException('BusHarness:ExcelValue', ...
            'Testcase "%s", Excel row %d, signal "%s": %s', ...
            char(testcase.Name), changes(i).Row, char(path), failure.message),failure));
    end
    first = find(time >= changes(i).Time, 1);
    if dynamicFormula
        data(first:end,1) = cast(formulaValue, 'like', sample);
    elseif isvector(sample)
        data(first:end,:) = repmat(reshape(current,1,[]), numel(time)-first+1, 1);
    else
        indices = repmat({':'}, 1, ndims(sample)+1);
        indices{end} = first:numel(time);
        data(indices{:}) = repmat(current, [ones(1,ndims(sample)), numel(time)-first+1]);
    end
end
value.(key) = setinterpmethod(timeseries(data,time), 'zoh');
end

function backupReloadFile(source, destination)
[ok, message] = copyfile(source, destination, 'f');
if ~ok
    error('BusHarness:ReloadFile', 'Could not copy "%s" to "%s": %s', source, destination, message);
end
end

function [model, excelFile] = selectHarnessFiles(toolVersion)
model = "";
excelFile = "";
dialog = uifigure('Name', char("Create Harness from Excel | v" + toolVersion), ...
    'Position', [180 180 700 224], 'Resize', 'off');
dialog.CloseRequestFcn = @(~,~) uiresume(dialog);
grid = uigridlayout(dialog, [4 3]);
grid.RowHeight = {40, 32, 32, 38};
grid.ColumnWidth = {92, '1x', 108};
grid.Padding = [20 12 20 12];
grid.RowSpacing = 9;
title = uilabel(grid, 'Text', 'Select a Simulink model and a test case Excel file', ...
    'FontSize', 17, 'FontWeight', 'bold');
title.Layout.Row = 1;
title.Layout.Column = [1 3];
modelLabel = uilabel(grid, 'Text', 'Model');
modelLabel.Layout.Row = 2;
modelLabel.Layout.Column = 1;
modelField = uieditfield(grid, 'text', 'Placeholder', 'Path to a .slx or .mdl file');
modelField.Layout.Row = 2;
modelField.Layout.Column = 2;
modelBrowse = uibutton(grid, 'Text', 'Select Model', 'ButtonPushedFcn', ...
    @(~,~) browse(modelField, {'*.slx;*.mdl', 'Simulink (*.slx, *.mdl)'}));
modelBrowse.Layout.Row = 2;
modelBrowse.Layout.Column = 3;
excelLabel = uilabel(grid, 'Text', 'Excel');
excelLabel.Layout.Row = 3;
excelLabel.Layout.Column = 1;
excelField = uieditfield(grid, 'text', 'Placeholder', 'Path to a .xlsx, .xls, or .xlsm file');
excelField.Layout.Row = 3;
excelField.Layout.Column = 2;
excelBrowse = uibutton(grid, 'Text', 'Select Excel', 'ButtonPushedFcn', ...
    @(~,~) browse(excelField, {'*.xlsx;*.xls;*.xlsm', 'Excel (*.xlsx, *.xls, *.xlsm)'}));
excelBrowse.Layout.Row = 3;
excelBrowse.Layout.Column = 3;
cancel = uibutton(grid, 'Text', 'Cancel', 'ButtonPushedFcn', @(~,~) uiresume(dialog));
cancel.Layout.Row = 4;
cancel.Layout.Column = 1;
submit = uibutton(grid, 'Text', 'Create Harness', 'BackgroundColor', [0.10 0.31 0.57], ...
    'FontColor', [1 1 1], 'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) accept());
submit.Layout.Row = 4;
submit.Layout.Column = 3;
uiwait(dialog);
if isvalid(dialog)
    delete(dialog);
end

    function browse(field, filter)
        [file, folder] = uigetfile(filter, 'Select File', pwd);
        if ~isequal(file, 0)
            field.Value = fullfile(folder, file);
        end
    end

    function accept()
        selectedModel = strtrim(string(modelField.Value));
        selectedExcel = strtrim(string(excelField.Value));
        [~,~,modelExt] = fileparts(selectedModel);
        [~,~,excelExt] = fileparts(selectedExcel);
        if ~isfile(selectedModel) || ~any(strcmpi(modelExt, [".slx", ".mdl"]))
            uialert(dialog, 'Select a .slx or .mdl model file.', 'Invalid Model');
            return
        end
        if ~isfile(selectedExcel) || ~any(strcmpi(excelExt, [".xlsx", ".xls", ".xlsm"]))
            uialert(dialog, 'Select a .xlsx, .xls, or .xlsm Excel file.', 'Invalid Excel File');
            return
        end
        model = selectedModel;
        excelFile = selectedExcel;
        uiresume(dialog);
    end
end

function [scenarioData, labels, editorNames, expectedNames, expectedTypes, ...
        expectedPorts, rules, comparisonNames, eventNames] = buildExcelScenarios(cases, inputs, outputs, busInputs, dictionary, designData, fixedStep, checkCancel)
expectedPorts = [];
inputPort = false(numel(inputs),1);
inputPort(busInputs) = true;
outputPort = startsWith(reshape(string({outputs.Type}), [], 1), "Bus:");
for c = 1:numel(cases)
    checkCancel();
    rows = cases(c).Rows;
    for k = 1:numel(rows)
        if rows(k).Type == "I"
            rows(k).Index = matchExcelBus(rows(k), inputs, inputPort);
        else
            rows(k).Index = matchExcelBus(rows(k), outputs, outputPort);
            expectedPorts(end+1) = rows(k).Index; %#ok<AGROW>
        end
    end
    cases(c).Rows = rows;
end
expectedPorts = unique(expectedPorts, 'sorted');
expectedTypes = reshape(string({outputs(expectedPorts).Type}), [], 1);
expectedNames = strtrim(extractAfter(expectedTypes, "Bus:")) + "_Exp";
expectedNames = string(matlab.lang.makeUniqueStrings(cellstr(expectedNames)));
expectedNames = expectedNames(:);
inputNames = reshape(string({inputs(busInputs).Name}), [], 1);
inputNames = matlab.lang.makeUniqueStrings(cellstr(inputNames), cellstr(expectedNames));
editorNames = [inputNames(:); cellstr(expectedNames)];
allPorts = [reshape(inputs(busInputs), [], 1); reshape(outputs(expectedPorts), [], 1)];
buses = cell(numel(allPorts),1);
ground = cell(numel(allPorts),1);
for k = 1:numel(allPorts)
    [buses{k}, ground{k}] = busGround(allPorts(k), dictionary, designData);
end
% Resolve output paths once before constructing the common verify list.
rules = struct('Port', {}, 'Signal', {}, 'Scalar', {}, 'Ordered', {}, 'Floating', {});
ruleKeys = strings(0,1);
for c = 1:numel(cases)
    checkCancel();
    rows = cases(c).Rows;
    for k = reshape(find(string({rows.Type}) == "O"), 1, [])
        outputIndex = find(expectedPorts == rows(k).Index, 1);
        [rows(k).Signal, sample] = validateExcelSignal(rows(k), ground{numel(busInputs)+outputIndex});
        key = string(rows(k).Index) + ":" + rows(k).Signal;
        if ~any(ruleKeys == key)
            ruleKeys(end+1,1) = key; %#ok<AGROW>
            rules(end+1) = struct('Port', rows(k).Index, ...
                'Signal', rows(k).Signal, 'Scalar', isscalar(sample), ...
                'Ordered', supportsOrdering(sample), 'Floating', isfloat(sample) || isa(sample,'half')); %#ok<AGROW>
        end
    end
    cases(c).Rows = rows;
end
% Each rule has a scenario-specific selector, including equality-only rules.
% Mode zero leaves the rule inactive until a matching output row sets it.
comparisonNames = "OutputComparison_" + string((1:numel(rules)).');
if ~isempty(comparisonNames)
    comparisonNames = string(matlab.lang.makeUniqueStrings(cellstr(comparisonNames), editorNames, namelengthmax));
    comparisonNames = comparisonNames(:);
    editorNames = [editorNames; cellstr(comparisonNames)];
end
eventNames = strings(0,1);
if ~isempty(rules)
    eventNames = string(matlab.lang.makeUniqueStrings( ...
        cellstr("OutputEventTime_" + string((1:numel(rules)).')), editorNames, namelengthmax));
    eventNames = eventNames(:);
    editorNames = [editorNames; cellstr(eventNames)];
end
labels = harnessScenarioNames(string({cases.Name}));
scenarioData = struct;
for c = 1:numel(cases)
    checkCancel();
    rows = cases(c).Rows;
    time = testcaseFormulaTimeline([0; reshape([rows.Time], [], 1); ...
        cases(c).DurationMs / 1000], rows, fixedStep);
    if numel(time) == 1
        time(end+1,1) = 1;
    end
    scenario = Simulink.SimulationData.Dataset;
    for k = 1:numel(allPorts)
        if k <= numel(busInputs)
            updates = rows(string({rows.Type}) == "I" & [rows.Index] == busInputs(k));
        else
            index = expectedPorts(k-numel(busInputs));
            updates = rows(string({rows.Type}) == "O" & [rows.Index] == index);
        end
        for n = 1:numel(updates)
            updates(n).Signal = validateExcelSignal(updates(n), ground{k});
        end
        try
            values = busTimeseries(ground{k}, buses{k}, designData, allPorts(k).Block, time, updates, "");
        catch failure
            throw(addCause(MException('BusHarness:TestcaseValue', 'Testcase "%s": %s', ...
                char(cases(c).Name), failure.message),failure));
        end
        scenario = addElement(scenario, values, editorNames{k});
    end
    for j = 1:numel(rules)
        rule = rules(j);
        busName = expectedNames(expectedPorts == rule.Port);
        updates = rows(string({rows.Type}) == "O" & [rows.Index] == rule.Port & string({rows.Signal}) == rule.Signal);
        track = comparisonTrack(updates, cases(c).DurationMs, busName, rule.Signal, false);
        scenario = addElement(scenario, track, char(comparisonNames(j)));
    end
    windows = integrationWindowTimeline(cases(c), fixedStep);
    for j = 1:numel(rules)
        rule = rules(j);
        busName = expectedNames(expectedPorts == rule.Port);
        updates = rows(string({rows.Type}) == "O" & [rows.Index] == rule.Port & string({rows.Signal}) == rule.Signal);
        track = comparisonTrack(updates, cases(c).DurationMs, busName, rule.Signal, true, windows);
        scenario = addElement(scenario, track, char(eventNames(j)));
    end
    scenarioData.(char(labels(c))) = scenario;
end
end

function configureOutputVerifies(assessment, ...
        rules, actualPorts, actualSymbols, expectedPorts, expectedSymbols, comparisonSymbols, eventSymbols, integrationMode, toleranceSymbol, period)
lines = strings(0,1);
for k = 1:numel(rules)
    rule = rules(k);
    actual = actualSymbols(actualPorts == rule.Port) + "." + rule.Signal;
    expected = expectedSymbols(expectedPorts == rule.Port) + "." + rule.Signal;
    mode = comparisonSymbols(k);
    gate = integrationMode + " == 0 || " + eventSymbols(k) + " > 0";
    operators = ["==", ">", "<", "~="];
    codes = [1, 4];
    if rule.Ordered, codes = 1:4; end
    for code = codes
        keyword = "elseif";
        if code == 1, keyword = "if"; end
        lines(end+1,1) = keyword + " " + mode + " == " + string(code) + " && (" + gate + ")"; %#ok<AGROW>
        lines(end+1,1) = "    " + verifyComparison(actual, operators(code), expected, rule.Scalar, rule.Floating, toleranceSymbol); %#ok<AGROW>
    end
    lines(end+1,1) = "end"; %#ok<AGROW>
end

% Library templates differ across Simulink releases. Install our own
% top-level step and remove the template steps from this new block.
steps = string(sltest.testsequence.findStep(assessment, 'Name', '.*', 'RegExp', 'on'));
roots = unique(regexprep(steps, '\..*$', ''), 'stable');
roots = roots(strlength(roots) > 0);
stepName = matlab.lang.makeUniqueStrings('VerifyOutputs', cellstr(roots), namelengthmax);
action = char(strjoin(lines, newline));
if isempty(roots)
    sltest.testsequence.addStep(assessment, stepName, 'Action', action);
else
    sltest.testsequence.addStepBefore(assessment, stepName, char(roots(1)), 'Action', action);
    for k = 1:numel(roots)
        sltest.testsequence.deleteStep(assessment, char(roots(k)));
    end
end
sltest.testsequence.setProperty(assessment, 'UpdateMethod', 'Discrete', ...
    'SampleTime', num2str(period, 17));
end

function line = verifyComparison(actual, operator, expected, scalar, floating, tolerance)
comparison = actual + " " + operator + " " + expected;
if floating && (operator == "==" || operator == "~=")
    within = "((" + actual + " == " + expected + ") | (abs(double(" + actual + ...
        ") - double(" + expected + ")) <= " + tolerance + "))";
    comparison = within;
    if operator == "~=", comparison = "~" + within; end
end
if ~scalar
    reduction = "all";
    if operator == "~=", reduction = "any"; end
    comparison = reduction + "(reshape(" + comparison + ", [], 1))";
end
line = "verify(" + comparison + ")";
end

function yes = supportsOrdering(sample)
yes = ~isenum(sample) && (isnumeric(sample) || islogical(sample) || isa(sample,'embedded.fi')) ...
    && isreal(sample);
end

function mode = outputMode(row)
try
    mode = testcaseOutputComparison(row.Value);
catch failure
    throw(addCause(MException('BusHarness:OutputComparison', 'Excel row %d: %s', row.Row, failure.message),failure));
end
end

function time = integrationWindowTimeline(testcase, fixedStep)
% An O row at the final timestamp also checks the sample at testcase end.
duration = testcase.DurationMs/1000;
time = unique([0; testcase.TimePoints(:); duration; duration + fixedStep/2]);
end

function track = comparisonTrack(rows, durationMs, bus, signal, isEventTime, windowTimes)
isWindow = nargin >= 6 && ~isempty(windowTimes);
time = unique([0; reshape([rows.Time],[],1); durationMs/1000]);
if isscalar(time), time(end+1,1) = time(1)+1; end
if isWindow
    time = windowTimes;
    % A signal is enabled only for the time group containing its O row.
    data = double(ismember(time, [rows.Time]));
elseif isEventTime
    % Keep MAT-only reload compatible with existing single-sample harnesses.
    data = -ones(numel(time),1);
    for k = 1:numel(rows)
        data(time >= rows(k).Time) = rows(k).Time;
    end
else
    data = zeros(numel(time),1,'uint8');
    for k = 1:numel(rows)
        data(time >= rows(k).Time) = outputMode(rows(k));
    end
end
track = setinterpmethod(timeseries(data,time),'zoh');
track.UserData = struct('OutputComparisonBus',bus,'OutputComparisonSignal',signal, ...
    'OutputComparisonEventTime',isEventTime,'OutputComparisonWindow',isWindow);
end

function value = testcaseSignalValue(row, sample)
operand = row.Value;
mode = uint8(1);
if row.Type == "O"
    [mode, operand] = testcaseOutputComparison(operand);
end
if any(mode == [2, 3]) && ~supportsOrdering(sample)
    error('BusHarness:OutputComparisonType', 'Operators > and < require a real numeric output.');
end
value = excelValue(operand, sample);
validateSignalValueRange(value, sample);
end

function period = verifySampleTime(cases, runnables)
% Use a common discrete interval for Excel changes and runnable schedules.
rows = vertcat(cases.Rows);
times = [rows.Time];
for k = 1:numel(runnables)
    times = [times, runnables(k).Rate]; %#ok<AGROW>
end
ticks = round(times(times > 0)*1e9);
ticks = unique(ticks(ticks > 0));
if isempty(ticks)
    period = 0.001;
    return
end
step = ticks(1);
for k = 2:numel(ticks)
    step = gcd(step, ticks(k));
end
period = step/1e9;
end

function index = matchExcelBus(row, ports, isBus)
names = reshape(string({ports.Name}), [], 1);
types = reshape(string({ports.Type}), [], 1);
matches = find(isBus & names == row.Bus);
if isempty(matches)
    matches = find(isBus & strtrim(erase(types, "Bus:")) == row.Bus);
end
if numel(matches) ~= 1
    error('BusHarness:ExcelBus', 'Excel row %d (%s): bus "%s" must match exactly one model port.', ...
        row.Row, char(row.Type), char(row.Bus));
end
index = matches(1);
end

function [path, value] = validateExcelSignal(row, bus)
path = row.Signal;
parts = split(path, ".");
if numel(parts) > 1 && parts(1) == row.Bus && ~isfield(bus, char(parts(1)))
    parts(1) = [];
    path = strjoin(parts, ".");
end
value = bus;
for k = 1:numel(parts)
    if ~isstruct(value) || ~isscalar(value) || ~isfield(value, char(parts(k)))
        error('BusHarness:ExcelSignal', 'Excel row %d: "%s" is not an element of bus "%s".', ...
            row.Row, char(row.Signal), char(row.Bus));
    end
    value = value.(char(parts(k)));
end
if isstruct(value)
    error('BusHarness:ExcelSignal', 'Excel row %d must name a leaf element, not a nested bus.', row.Row);
end
end

function [bus, ground] = busGround(port, dictionary, designData)
busName = char(strtrim(extractAfter(port.Type, "Bus:")));
bus = dictionaryBus(designData, string(busName));
scope = dictionary;
if isempty(bus)
    bus = slResolve(busName, port.Block);
    scope = [];
end
ground = Simulink.Bus.createMATLABStruct(busName, [], 1, scope);
end

function data = leafSamples(sample, element, time, updates, path)
if isstruct(updates) && ~isempty(element.Min) && element.Min > 0
    sample(:) = element.Min;
end
if isscalar(element.Dimensions)
    data = repmat(reshape(sample, 1, []), numel(time), 1);
else
    data = repmat(sample, [ones(1, numel(element.Dimensions)), numel(time)]);
end
if isempty(updates)
    return
end
updates = updates([updates.Signal] == path);
for k = 1:numel(updates)
    update = updates(k);
    try
        [dynamicFormula, coefficient, clock] = testcaseTimeFormula(update.Value);
        if dynamicFormula
            if update.Type ~= "I"
                error('BusHarness:TimeFormulaInputOnly', ...
                    'Time formulas are supported only for input (I) signals.');
            end
            if ~isscalar(sample) || ~(isnumeric(sample) || islogical(sample))
                error('BusHarness:TimeFormulaType', ...
                    'Time formulas require a scalar numeric input signal.');
            end
            from = find(time >= update.Time, 1);
            formulaValue = coefficient * time(from:end);
            if strcmpi(clock, 'EnableTime')
                formulaValue = coefficient * (time(from:end) - update.Time);
            end
            validateSignalValueRange(formulaValue, sample);
        else
            requested = testcaseSignalValue(update, sample);
            sample(:) = requested;
        end
    catch failure
        throw(addCause(MException('BusHarness:ExcelValue', 'Excel row %d: invalid Value for "%s". %s', ...
            update.Row, char(path), failure.message),failure));
    end
    from = find(time >= update.Time, 1);
    if dynamicFormula
        data(from:end,1) = cast(formulaValue, 'like', sample);
    elseif isscalar(element.Dimensions)
        data(from:end,:) = repmat(reshape(sample, 1, []), numel(time)-from+1, 1);
    else
        shape = [ones(1, numel(element.Dimensions)), numel(time)-from+1];
        indices = repmat({':'}, 1, numel(element.Dimensions));
        data(indices{:},from:end) = repmat(sample, shape);
    end
end
end

function value = excelValue(raw, sample)
%EXCELVALUE Accept literals and named variables from MATLAB Base Workspace.
% Read only single identifiers; never eval arbitrary Excel expressions.
text = string(excelText(raw));
if isstring(sample)
    % Preserve existing string-valued bus elements; resolve an existing
    % base-workspace string parameter when the user supplies its name.
    value = string(raw);
    if isvarname(char(text)) && evalin('base', sprintf('exist(''%s'',''var'')', char(text))) == 1
        value = resolveBaseValue(text);
        if ~(ischar(value) || isstring(value))
            error('BusHarness:ParameterType', ...
                'Parameter "%s" must contain text for a string signal.', char(text));
        end
        value = string(value);
    end
    return
end
number = str2double(text);
if isenum(sample)
    if isfinite(number) && isreal(number)
        value = feval(class(sample), number);
        return
    end
    [members, names] = enumeration(class(sample));
    match = find(strcmp(names, text));
    if numel(match) == 1
        value = members(match);
        return
    end
elseif islogical(sample) && any(strcmpi(text, ["true", "false"]))
    value = strcmpi(text, "true");
    return
elseif isfinite(number) && isreal(number)
    % Keep numeric literals uncast; validate the destination datatype before
    % assignment. E.g. Boolean=2 and uint8=256 must fail, not saturate.
    value = number;
    return
end
% For anything not recognized as a literal/enum member, interpret the
% Excel cell as a parameter NAME, not a MATLAB expression.
if ~isvarname(char(text))
    error('BusHarness:ExcelValueLiteral', ...
        'Value "%s" is neither a valid literal nor a Base Workspace parameter name.', char(text));
end
value = resolveBaseValue(text);
if isenum(sample)
    if isa(value, class(sample))
        % Already the correct enumeration type.
    elseif isnumeric(value) && isscalar(value) && isfinite(value) && isreal(value)
        value = feval(class(sample), double(value));
    else
        error('BusHarness:ParameterType', ...
            'Parameter "%s" must contain a compatible enum member or numeric value.', char(text));
    end
elseif islogical(sample)
    if ~(isnumeric(value) || islogical(value)) || ~isreal(value) || ...
            any(~isfinite(double(value(:)))) || any(~ismember(double(value(:)), [0, 1]))
        error('BusHarness:ParameterType', ...
            'Parameter "%s" must contain Boolean values (0 or 1).', char(text));
    end
    value = logical(value);
else
    if ~isnumeric(value) && ~islogical(value)
        error('BusHarness:ParameterType', ...
            'Parameter "%s" must contain numeric values for this signal.', char(text));
    end
    if ~isreal(value) || any(~isfinite(double(value(:))))
        error('BusHarness:ParameterType', ...
            'Parameter "%s" must contain finite real values.', char(text));
    end
end
if numel(value) ~= 1 && numel(value) ~= numel(sample)
    error('BusHarness:ParameterSize', ...
        'Parameter "%s" contains %d values, but the signal expects %d.', ...
        char(text), numel(value), numel(sample));
end
end

function validateSignalValueRange(value, sample)
% Reject out-of-range BEFORE assignment (integer/fi casts may saturate).
if isenum(sample)
    if ~isa(value,class(sample))
        error('BusHarness:ValueType','Value must belong to enum %s.',class(sample));
    end
    return
end
if isstring(sample) || ischar(sample), return; end
if ~(isnumeric(value) || islogical(value)) || ...
        ~isreal(value) || any(~isfinite(double(value(:))))
    error('BusHarness:ValueType','Value must be finite real numeric data.');
end
v = double(value(:));
if islogical(sample)
    lo = 0; hi = 1;
elseif isinteger(sample)
    lo = double(intmin(class(sample)));
    hi = double(intmax(class(sample)));
elseif isa(sample,'embedded.fi')
    lo = double(lowerbound(sample));
    hi = double(upperbound(sample));
elseif isa(sample,'single')
    lo = -double(realmax('single')); hi = double(realmax('single'));
elseif isa(sample,'double')
    lo = -realmax('double'); hi = realmax('double');
else
    % Unknown custom numeric types: do not silently cast unchecked data.
    error('BusHarness:ValueType', ...
        'Unsupported signal datatype %s for range validation.',class(sample));
end
if any(v<lo | v>hi)
    bad = v(find(v<lo | v>hi,1));
    error('BusHarness:ValueRange', ...
        'Value %.15g exceeds datatype %s range [%.15g, %.15g].', ...
        bad,class(sample),lo,hi);
end
if (isinteger(sample) || isa(sample,'embedded.fi')) && ...
        ~isa(sample,'embedded.fi') && any(v~=fix(v))
    error('BusHarness:ValueRange', ...
        'Datatype %s requires integer values; received %.15g.',class(sample),v(find(v~=fix(v),1)));
end
end

function value = resolveBaseValue(name)
% Resolve only MATLAB variable names to prevent evaluating Excel formulas.
identifier = char(name);
if evalin('base', sprintf('exist(''%s'',''var'')', identifier)) ~= 1
    error('BusHarness:MissingParameter', ...
        'Parameter "%s" does not exist in MATLAB Base Workspace.', identifier);
end
try
    value = evalin('base', identifier);
    if isa(value, 'Simulink.Parameter')
        value = value.Value;
    end
catch failure
    throw(addCause(MException('BusHarness:ParameterRead', ...
        'Cannot read parameter "%s" from Base Workspace: %s', identifier, failure.message),failure));
end
if isempty(value)
    error('BusHarness:ParameterEmpty', ...
        'Parameter "%s" is empty in MATLAB Base Workspace.', identifier);
end
end

function sourceY = connectRunnables(harness, modelInports, inputs, runnablePorts, sourceY)
% Normalize a scalar period and [period 0] to the same schedule.
rates = zeros(numel(runnablePorts), 2);
for k = 1:numel(runnablePorts)
    rate = inputs(runnablePorts(k)).Rate;
    rates(k, 1:numel(rate)) = rate;
end
schedules = unique(rates, 'rows', 'stable');
for group = 1:size(schedules, 1)
    members = runnablePorts(all(rates == schedules(group, :), 2));
    generator = add_block('simulink/Ports & Subsystems/Function-Call Generator', ...
        sprintf('%s/Call_Rate_%d', harness, group), ...
        'MakeNameUnique','on','Position', [65 sourceY 220 sourceY+30]);
    parameters = fieldnames(get_param(generator, 'DialogParameters'));
    rateParameter = parameters(strcmpi(parameters, 'sample_time') | ...
        strcmpi(parameters, 'sampleTime'));
    if isempty(rateParameter)
        error('BusHarness:GeneratorSampleTime', ...
            'Cannot identify the Function-Call Generator sample time parameter.');
    end
    set_param(generator, rateParameter{1}, mat2str(inputs(members(1)).Rate, 17));
    generatorPorts = get_param(generator, 'PortHandles');
    sourceY = splitRunnableCalls(harness, generatorPorts.Outport, ...
        modelInports(members), group, sourceY);
end
end

function nextY = splitRunnableCalls(harness, source, destinations, group, sourceY)
% Each split calls its top branch first. A chain also works on releases
% where a Function-Call Split only provides two outputs.
for branch = 1:numel(destinations)-1
    y = sourceY + 42*(branch-1);
    split = add_block('simulink/Ports & Subsystems/Function-Call Split', ...
        sprintf('%s/Split_Rate_%d_%d', harness, group, branch), ...
        'MakeNameUnique','on','Position', [275 y 305 y+30]);
    splitPorts = get_param(split, 'PortHandles');
    add_line(harness, source, splitPorts.Inport(1), 'autorouting', 'on');
    add_line(harness, splitPorts.Outport(1), destinations(branch), 'autorouting', 'on');
    source = splitPorts.Outport(2);
end
add_line(harness, source, destinations(end), 'autorouting', 'on');
nextY = sourceY + max(55, 42*(numel(destinations)-1)+15);
end

function [inputs, outputs] = inspectSourceModel(model, designData)
feval(model, [], [], [], 'compile');
finish = onCleanup(@() feval(model, [], [], [], 'term')); %#ok<NASGU>
inputs = inspectPorts(model, 'Inport', designData);
outputs = inspectPorts(model, 'Outport', designData);
end

function ports = inspectPorts(model, direction, designData)
template = struct('Name', "", 'PortName', "", 'Type', "", 'Block', '', ...
    'Runnable', false, 'Rate', [], 'Adapt', false);
ports = repmat(template, 0, 1);
isInput = strcmp(direction, 'Inport');
blocks = find_system(model, 'SearchDepth', 1, 'BlockType', direction);
for index = 1:numel(blocks)
    block = blocks{index};
    number = str2double(get_param(block, 'Port'));
    if number <= numel(ports) && ~isempty(ports(number).Block)
        continue
    end
    port = template;
    port.Block = block;
    handles = get_param(block, 'PortHandles');
    compiled = get_param(block, 'CompiledPortDataTypes');
    if isInput
        handle = handles.Outport(1);
        raw = string(compiled.Outport{1});
    else
        handle = handles.Inport(1);
        raw = string(compiled.Inport{1});
    end
    parameters = get_param(block, 'ObjectParameters');
    isElement = isfield(parameters, 'IsBusElementPort') && ...
        strcmp(get_param(block, 'IsBusElementPort'), 'on');
    path = string(block);
    port.Name = string(get_param(block, 'Name'));
    if isElement
        port.Name = string(get_param(block, 'PortName'));
        path = string(model) + "/" + port.Name;
    end

    port.PortName = port.Name;

    % The explicit runnable setting and compiled function-call type take
    % precedence over bus metadata and name matching.
    port.Runnable = isInput && (raw == "fcn_call" || ...
        (isfield(parameters, 'OutputFunctionCall') && ...
         strcmp(get_param(block, 'OutputFunctionCall'), 'on')));
    if port.Runnable
        port.Type = "fcn_call";
        port.Rate = runnableRate(block);
        ports(number, 1) = port;
        continue
    end

    declared = string(get_param(char(path), 'OutDataTypeStr'));
    compiledBus = any(string(get_param(handle, 'CompiledBusType')) == ...
        ["VIRTUAL_BUS", "NON_VIRTUAL_BUS"]);
    isLeaf = isElement && ~isempty(get_param(block, 'Element'));
    signalName = "";
    hierarchyBus = "";
    if ~isLeaf
        line = get_param(handle, 'Line');
        if line > 0
            signalName = string(get_param(line, 'Name'));
        end
        if compiledBus
            hierarchy = get_param(handle, 'SignalHierarchy');
            if isscalar(hierarchy) && isstruct(hierarchy) && isfield(hierarchy, 'BusObject')
                hierarchyBus = string(hierarchy.BusObject);
                if signalName == "" && isfield(hierarchy, 'SignalName')
                    signalName = string(hierarchy.SignalName);
                end
            end
        end
    end
    existingType = asBusType(declared, block);
    if existingType == "" && ~isLeaf
        existingType = asBusType(raw, block);
        if existingType == ""
            existingType = asBusType(hierarchyBus, block);
        end
    end
    candidates = unique([signalName, port.Name], 'stable');
    for candidate = candidates
        if ~isempty(dictionaryBus(designData, candidate))
            port.Name = candidate;
            port.Type = "Bus: " + candidate;
            break
        end
    end
    if port.Type == "" && existingType ~= ""
        port.Type = existingType;
    end
    if port.Type == ""
        if compiledBus || isLeaf
            error('BusHarness:MissingDictionaryBus', ...
                'Bus port %d (%s) needs a matching Simulink.Bus in the linked SLDD. Names checked: %s.', ...
                number, char(path), char(strjoin(candidates(candidates ~= ""), ", ")));
        end
        port.Type = raw;
    end
    port.Adapt = ~isInput && startsWith(port.Type, "Bus:") && port.Type ~= existingType;
    if existingType ~= "" && port.Adapt
        error('BusHarness:BusTypeMismatch', ...
            'Output "%s" already uses %s, while the dictionary name match gives %s.', ...
            char(path), char(existingType), char(port.Type));
    end
    ports(number, 1) = port;
end
end

function rate = runnableRate(block)
expression = get_param(block, 'SampleTime');
rate = str2double(expression);
if isnan(rate)
    try
        rate = slResolve(expression, block);
    catch failure
        throw(addCause(MException('BusHarness:RunnableSampleTime', ...
            'Cannot resolve Sample time "%s" on runnable "%s". %s', ...
            expression, block, failure.message),failure));
    end
end
if isa(rate, 'Simulink.Parameter')
    rate = rate.Value;
end
if isequal(rate, -1) || isequal(rate, [-1 0])
    rate = get_param(block, 'CompiledSampleTime');
end
if ~isnumeric(rate) || ~isreal(rate) || ~isvector(rate) || ...
        isempty(rate) || numel(rate) > 2 || any(~isfinite(rate(:))) || rate(1) <= 0
    error('BusHarness:RunnableSampleTime', ...
        ['Runnable "%s" has Sample time "%s" and no positive periodic rate. ' ...
         'Set a discrete sample time on the source runnable Inport.'], block, expression);
end
rate = double(reshape(rate, 1, []));
end

function type = asBusType(candidate, block)
type = "";
candidate = strtrim(candidate);
if startsWith(candidate, "Bus:")
    name = strtrim(extractAfter(candidate, "Bus:"));
    if name ~= ""
        type = "Bus: " + name;
    end
elseif isvarname(candidate) && candidate ~= "auto"
    try
        object = slResolve(char(candidate), block);
        if isa(object, 'Simulink.Bus')
            type = "Bus: " + candidate;
        end
    catch
        % Built-in types and unresolved names are not named bus objects.
    end
end
end

function bus = dictionaryBus(designData, name)
bus = [];
if isempty(designData) || ~isvarname(name) || ~exist(designData, char(name))
    return
end
entries = getEntry(designData, char(name));
if numel(entries) ~= 1
    error('BusHarness:DuplicateDictionaryEntry', ...
        'The linked SLDD and its references contain multiple entries named "%s".', char(name));
end
value = getValue(entries);
if isa(value, 'Simulink.Bus')
    bus = value;
end
end

function values = busTimeseries(groundValues, bus, designData, context, time, updates, prefix)
if nargin == 5
    updates = [];
    prefix = "";
end
if ~isscalar(groundValues)
    error('BusHarness:BusArray', 'Arrays of buses are not supported by this scenario generator.');
end
values = struct;
for k = 1:numel(bus.Elements)
    element = bus.Elements(k);
    sample = groundValues.(element.Name);
    path = string(element.Name);
    if prefix ~= ""
        path = prefix + "." + path;
    end
    if isstruct(sample)
        nestedName = strtrim(erase(string(element.DataType), "Bus:"));
        nestedBus = dictionaryBus(designData, nestedName);
        if isempty(nestedBus)
            nestedBus = slResolve(char(nestedName), context);
        end
        values.(element.Name) = busTimeseries(sample, nestedBus, designData, context, time, updates, path);
    else
        data = leafSamples(sample, element, time, updates, path);
        values.(element.Name) = setinterpmethod(timeseries(data, time), 'zoh');
    end
end
end

function names = connectAssessmentInputs(harness, assessment, outputPorts, types, selected, adaptOutput, signalNames)
selectedPorts = find(selected);
names = strings(numel(selectedPorts),1);
for k = 1:numel(selectedPorts)
    portNumber = selectedPorts(k);
    baseName = matlab.lang.makeValidName(char(signalNames(portNumber)));
    if isempty(baseName)
        baseName = sprintf('OutBus_%d', portNumber);
    end
    existing = sltest.testsequence.findSymbol(assessment);
    name = matlab.lang.makeUniqueStrings(baseName, existing, namelengthmax);
    before = get_param(assessment, 'PortHandles');
    sltest.testsequence.addSymbol(assessment, name, 'Data', 'Input');
    sltest.testsequence.editSymbol(assessment, name, 'DataType', char(types(portNumber)));
    after = get_param(assessment, 'PortHandles');
    destination = setdiff(after.Inport, before.Inport, 'stable');
    if numel(destination) ~= 1
        error('BusHarness:AssessmentMapping', ...
            'Cannot identify the new Test Assessment input for model output %d.', portNumber);
    end
    source = outputPorts(portNumber);
    if adaptOutput(portNumber)
        position = get_param(source, 'Position');
        conversion = add_block('simulink/Signal Attributes/Signal Conversion', ...
            [harness '/' baseName '_Type'], 'MakeNameUnique', 'on', ...
            'ConversionOutput', 'Nonvirtual bus', 'OutDataTypeStr', char(types(portNumber)), ...
            'Position', [position(1)+45, position(2)-10, position(1)+85, position(2)+10]);
        conversionPorts = get_param(conversion, 'PortHandles');
        add_line(harness, source, conversionPorts.Inport, 'autorouting', 'on');
        source = conversionPorts.Outport;
    end
    add_line(harness, source, destination, 'autorouting', 'on');
    names(k) = string(name);
end
end

function text = excelText(value)
if isempty(value) || (isscalar(value) && ismissing(value))
    text = '';
else
    text = char(strtrim(string(value)));
end
end


function taken = harnessNameTaken(name, folder)
% Only actual harness model files inside the project's input folder reserve
% numeric suffixes. Ignore open block diagrams, MATLAB path copies and
% orphan *_Inputs.mat files from previously deleted harnesses.
taken = isfile(fullfile(folder, [name '.slx'])) || ...
    isfile(fullfile(folder, [name '.mdl']));
end
