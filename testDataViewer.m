function viewer = testDataViewer(parent, appendDiagnostic, signalsPanel)
%TESTDATAVIEWER Input/Output result inspector embedded in Simulink Testing.
% The viewer is read-only; it does not alter datasets or Test Manager runs.
if nargin < 3
    host = uigridlayout(parent,[1 2],'ColumnWidth',{'1x','2x'});
    signalsPanel = uipanel(host,'Title','Signals');
    parent = uipanel(host,'Title','Test Viewer');
end
if nargin < 2
    appendDiagnostic = @(lines) warning('SimulinkTesting:DataViewer','%s',strjoin(lines,newline));
end
ink = [0.12 0.19 0.30];
closeIcon = fullfile(fileparts(mfilename('fullpath')),'icons','close.svg');
state = struct('Names',strings(0,1),'ScenarioFile','', ...
    'Results',struct('Name',{},'Status',{},'Signals',{}),'SampleTime',NaN, ...
    'PlotDiagnostic','', 'Integration',false,'Tolerance',0,'FloatingPaths',strings(0,1), 'ExcelInputs',struct('Name',{},'Signals',{}), ...
    'ExcelName','','CheckedSignals',strings(0,1), ...
    'ExcelOutputs',struct('Name',{},'Signals',{}), ...
    'OutputChoices',strings(0,1),'SelectedCase','');
scenarioCache = struct('Name',{},'Modified',{},'Bytes',{},'Signals',{}, ...
    'Comparisons',{});
outputNames = strings(0,1);
outputColors = zeros(0,1);
inputNames = strings(0,1);
rightGrid = uigridlayout(parent,[6 1],'RowHeight',{30,26,28,18,'1x',34}, ...
    'Padding',[4 2 4 3],'RowSpacing',0);
heading = uigridlayout(rightGrid,[1 4],'ColumnWidth',{'1x',152,92,90},'Padding',[0 0 0 0]);
caseTitle = uilabel(heading,'Text','No testcase selected','FontWeight','bold','FontSize',15,'FontColor',ink);
info = uilabel(heading,'Text','','FontColor',ink);
badge = uilabel(heading,'Text','NOT RUN','HorizontalAlignment','center','FontWeight','bold','FontColor',[1 1 1]);
uibutton(heading,'Text','Clear View','ButtonPushedFcn',@(~,~) runDataAction("Clear plots",@clearPlots));
signalHost = uigridlayout(signalsPanel,[1 1],'Padding',[2 2 2 2]);
signalTabs = uitabgroup(signalHost);
inputTab = uitab(signalTabs,'Title','Input');
outputTab = uitab(signalTabs,'Title','Output');
inputGrid = uigridlayout(inputTab,[2 1],'RowHeight',{27,'1x'},'Padding',[4 4 4 4],'RowSpacing',3);
outputGrid = uigridlayout(outputTab,[2 1],'RowHeight',{27,'1x'},'Padding',[4 4 4 4],'RowSpacing',3);
inputSearch = uieditfield(inputGrid,'text','Placeholder','Search input by bus or signal name...', ...
    'ValueChangingFcn',@(~,evt) runDataAction("Filter inputs",@() filterInputList(evt.Value)));
inputSearch.ValueChangedFcn = inputSearch.ValueChangingFcn;
signalSearch = uieditfield(outputGrid,'text','Placeholder','Search output by bus or signal name...');
inputList = uitable(inputGrid,'Data',table(false(0,1),strings(0,1), ...
    'VariableNames',{'Selected','Signal'}), ...
    'ColumnName',{'Plot','Input Signals (Excel)'}, ...
    'ColumnEditable',[true false],'ColumnWidth',{55,'auto'}, ...
    'RowName',{},'CellEditCallback',@(~,evt) runDataAction("Select input signal",@() chooseSignal(evt)));
signalSearch.ValueChangingFcn = @(~,evt) runDataAction("Filter outputs", ...
    @() filterOutputList(evt.Value));
signalSearch.ValueChangedFcn = signalSearch.ValueChangingFcn;
signalList = uitable(outputGrid,'Data',table(false(0,1),strings(0,1), ...
    'VariableNames',{'Selected','Signal'}), ...
    'ColumnName',{'Plot','Output Signals (Excel)'}, ...
    'ColumnEditable',[true false],'ColumnWidth',{55,'auto'}, ...
    'RowName',{},'CellEditCallback',@(~,evt) runDataAction("Select output signal",@() chooseOutputSignal(evt)), ...
    'CellSelectionCallback',@(~,evt) runDataAction("Show output signal",@() showOutputByName(evt)));
position = uigridlayout(rightGrid,[1 3], ...
    'ColumnWidth',{120,'1x',95},'Padding',[0 0 0 0], ...
    'ColumnSpacing',8);
uilabel(position,'Text','Cursor (seconds)');
cursor = uislider(position,'Limits',[0 1],'Value',0,'MajorTicks',[], ...
    'ValueChangingFcn',@(~,evt) sliderChanging(evt), ...
    'ValueChangedFcn',@(src,evt) sliderChanged(src,evt));
cursorTime = uieditfield(position,'numeric','Value',0, ...
    'Tooltip','Enter a time in seconds and press Enter', ...
    'ValueChangedFcn',@(src,~) runDataAction("Set cursor time",@() changeCursor(src.Value)));
% SDI-style drag tools.
% Mouse drag outlines the area; fit commands do not depend on mode.
zoomBar = uigridlayout(rightGrid,[1 6], ...
    'ColumnWidth',{162,92,70,82,82,'1x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',4);
zoomPicker = uidropdown(zoomBar,'Items', ...
    {'Cursor','Zoom In','Zoom Time','Zoom Y'},'Value','Cursor', ...
    'Tooltip','Choose a pointer: drag a rectangle for Zoom In, horizontal range for Zoom Time, or vertical range for Zoom Y', ...
    'ValueChangedFcn',@(src,~) runDataAction("Change pointer mode",@() changePointerMode(src.Value)));
uibutton(zoomBar,'Text','- Zoom Out', ...
    'Tooltip','Zoom out by 2x; uses the current time cursor and selected subplot', ...
    'ButtonPushedFcn',@(~,~) runDataAction("Zoom out",@() changeZoom('out')));
uibutton(zoomBar,'Text','Fit [ ]', ...
    'Tooltip','Fit to view (Space)', ...
    'ButtonPushedFcn',@(~,~) runDataAction("Fit plots",@() fitView('all')));
uibutton(zoomBar,'Text','Fit X', ...
    'Tooltip','Fit to view in time (Ctrl+Alt+T)', ...
    'ButtonPushedFcn',@(~,~) runDataAction("Fit time axis",@() fitView('x')));
uibutton(zoomBar,'Text','Fit Y', ...
    'Tooltip','Fit selected subplot to view in Y (Ctrl+Alt+Y)', ...
    'ButtonPushedFcn',@(~,~) runDataAction("Fit value axis",@() fitView('y')));
focusLabel = uilabel(zoomBar,'Text','Cursor | plot 1', ...
    'FontColor',ink,'FontSize',10, ...
    'Tooltip','Select a subplot by clicking it; drag to zoom using the chosen pointer');
diagnosticLabel = uilabel(rightGrid,'Text','Right-click a testcase and choose View Signals.', ...
    'FontColor',ink,'FontSize',11);
% Only the signal rows scroll. The time ruler stays below the viewport.
stackHost = uipanel(rightGrid,'BorderType','none','AutoResizeChildren','off');
scroll = uigridlayout(stackHost,[1 1],'Scrollable','on','Padding',[0 0 0 0], ...
    'RowSpacing',0,'BackgroundColor',[1 1 1]);
timeHost = uipanel(rightGrid,'BorderType','none','AutoResizeChildren','off', ...
    'BackgroundColor',[1 1 1],'Visible','off');
timeAxis = uiaxes(timeHost,'Units','pixels','YTick',[],'YColor','none', ...
    'FontSize',10,'Box','off','Tag','SharedTimeAxis');
timeAxis.Toolbar.Visible = 'off';
disableDefaultInteractivity(timeAxis);
timeAxis.XLabel.String = 'Time (s)';
minRowHeight = 84;
view = struct('Info',info,...
    'SignalList',signalList, ...
    'SignalSearch',signalSearch,'Cursor',cursor,'CursorTime',cursorTime,'Scroll',scroll, ...
    'Diagnostic',diagnosticLabel, ...
    'Traces',{{}},'Markers',{{}},'Readouts',{{}},'CurrentSignals',[], ...
    'Axes',{{}},'DataYLimits',zeros(0,2),'FullXLim',[0 1], ...
    'FocusedAxis',1,'Focus',focusLabel,'ZoomMode',zoomPicker,'Pointer','Cursor', ...
    'CursorValue',0);
stackHost.SizeChangedFcn = @(~,~) sizeStack();
timeHost.SizeChangedFcn = @(~,~) alignTimeAxis();
viewer.select = @selectScenario;
viewer.report = @showReport;
viewer.setResults = @setResults;
viewer.clear = @clearAll;
viewer.setExcelInputs = @setExcelInputs;
% Hotkeys are scoped to this app figure; existing keyboard handler is
% preserved and invoked for keys the viewer does not handle.
viewerFigure = ancestor(parent,'figure');
priorKeyHandler = viewerFigure.WindowKeyPressFcn;
viewerFigure.WindowKeyPressFcn = @handleZoomKey;
% While dragging we temporarily replace the existing app mouse-move
% callback. Restore it immediately on mouse up.
dragState = struct('Active',false,'Axis',[], ...
    'Start',[0 0],'Rectangle',[], 'MotionCallback',[], 'UpCallback',[]);


    function reportDataFailure(label, failure)
        appendDiagnostic(buildFailureLines(failure, "Data — " + string(label)));
    end

    function runDataAction(label, action)
        try
            action();
        catch failure
            reportDataFailure(label, failure);
        end
    end

    function clearAll()
        state.Names = strings(0,1);
        state.Results = struct('Name',{},'Status',{},'Signals',{});
        state.SampleTime = NaN;
        state.ScenarioFile = '';
        scenarioCache = scenarioCache([]);
        state.CheckedSignals = strings(0,1);
        state.OutputChoices = strings(0,1);
        state.SelectedCase = '';
        state.ExcelName = '';
        safelyRebuildCases();
    end

    function setExcelInputs(files,commonFiles)
        if nargin < 2, commonFiles = {}; end
        try
            state.ExcelInputs = readHarnessExcelInputSignals(files,commonFiles);
            state.ExcelOutputs = readHarnessExcelOutputSignals(files,commonFiles);
        catch err
            state.ExcelInputs = struct('Name',{},'Signals',{});
            state.ExcelOutputs = struct('Name',{},'Signals',{});
            view.Diagnostic.Text = ['Excel signal list: ' err.message];
            reportDataFailure('Read Excel signal lists',err);
        end
        safelyRebuildCases();
    end

    function selectScenario(name,excelName,file)
        if isempty(state.Names)
            state.ScenarioFile = char(file);
        end
        state.ExcelName = char(excelName);
        displayCase(string(name));
    end

    function showReport(name,excelName)
        idx = find(strcmp({state.Results.Name},name),1);
        if isempty(idx)
            uialert(viewerFigure,'Run this testcase to view its report.','Testcase report','Icon','info');
            return
        end
        item = state.Results(idx);
        reportNames = namesForOutput(name,excelName);
        reportColors = outputRowColors(reportNames,string(name));
        labels = repmat("Unchecked / unavailable",numel(reportNames),1);
        labels(reportColors > 0) = "Pass";
        labels(reportColors < 0) = "Fail";
        summary = ["Testcase: " + string(excelName); "Run: " + string(item.Status)];
        if state.Integration, summary(end+1,1) = "Output: " + string(item.OutputStatus); end
        summary = [summary; reportNames(:) + " — " + labels];
        if isempty(item.Signals), summary(end+1,1) = string(item.Diagnostic); end
        uialert(viewerFigure,char(strjoin(summary,newline)),'Testcase report','Icon','info');
    end

    function clearPlots()
        state.CheckedSignals = strings(0,1);
        state.OutputChoices = strings(0,1);
        filterInputList(inputSearch.Value);
        filterOutputList(signalSearch.Value);
        render();
    end

    function removePlot(signal)
        if isfield(signal,'Time')
            names = state.CheckedSignals;
        else
            names = state.OutputChoices;
        end
        keep = true(size(names));
        for k = 1:numel(names)
            keep(k) = ~signalMatches(signal.Name,names(k));
        end
        if isfield(signal,'Time')
            state.CheckedSignals = names(keep);
            filterInputList(inputSearch.Value);
        else
            state.OutputChoices = names(keep);
            filterOutputList(signalSearch.Value);
        end
        render();
    end

    function setResults(testResults, scenarioFile, sampleTime, integration, tolerance, floatingPaths)
        state.Tolerance = 0;
        state.FloatingPaths = strings(0,1);
        if nargin >= 6
            state.Tolerance = tolerance;
            state.FloatingPaths = floatingPaths;
        end
        state.Integration = 0;
        if nargin >= 4, state.Integration = double(integration); end
        % A result is Name, Status, Signals with individual Name, Time, Data.
        state.Results = testResults;
        if isempty(testResults)
            state.Names = strings(0,1);
        else
            state.Names = reshape(string({testResults.Name}),[],1);
        end
        state.ScenarioFile = char(scenarioFile);
        scenarioCache = scenarioCache([]);
        if nargin >= 3, state.SampleTime = double(sampleTime); end
        state.SelectedCase = '';
        state.ExcelName = '';
        state.CheckedSignals = strings(0,1);
        state.OutputChoices = strings(0,1);
        state.PlotDiagnostic = '';
        safelyRebuildCases();
    end

    function [signals, diagnostic, comparisons] = cachedScenario(name)
        fileInfo = dir(state.ScenarioFile);
        diagnostic = '';
        if isscalar(fileInfo) && ~fileInfo.isdir
            hit = find(string({scenarioCache.Name}) == string(name) & ...
                [scenarioCache.Modified] == fileInfo.datenum & ...
                [scenarioCache.Bytes] == fileInfo.bytes,1);
            if ~isempty(hit)
                signals = scenarioCache(hit).Signals;
                comparisons = scenarioCache(hit).Comparisons;
                return
            end
        end
        [signals, diagnostic, comparisons, readFailure] = readScenario(state.ScenarioFile,name);
        if ~isempty(readFailure)
            reportDataFailure("Read scenario " + string(name) + " in " + string(state.ScenarioFile),readFailure);
        end
        if isempty(diagnostic) && isscalar(fileInfo) && ~fileInfo.isdir
            % Bound memory to two cases, enough for simultaneous Input and Output.
            scenarioCache(end+1) = struct('Name',string(name), ...
                'Modified',fileInfo.datenum,'Bytes',fileInfo.bytes, ...
                'Signals',signals,'Comparisons',comparisons);
            if numel(scenarioCache) > 2
                scenarioCache(1) = [];
            end
        end
    end

    function safelyRebuildCases()
        try
            rebuildCases();
        catch e
            v = view;
            v.Diagnostic.Text = ['Testcase list error: ' e.message];
            showMessage(v,['Could not refresh testcase list: ' e.message]);
            reportDataFailure("Refresh testcase list",e);
        end
    end

    function rebuildCases()
        displayCase(string(state.SelectedCase));
    end

    function displayCase(name)
        if ~strcmp(name,state.SelectedCase)
            state.CheckedSignals = strings(0,1);
            state.OutputChoices = strings(0,1);
            view.CursorValue = 0;
        end
        state.SelectedCase = char(name);
        badge.BackgroundColor = [0.42 0.47 0.55];
        badge.Text = 'NOT RUN';
        info.Text = '';
        caseTitle.Text = state.ExcelName;
        if name == "", caseTitle.Text = 'No testcase selected'; end
        caseTitle.Tooltip = caseTitle.Text;
        idx = find(strcmp({state.Results.Name},name),1);
        if ~isempty(idx)
            item = state.Results(idx);
            badge.Text = upper(char(item.Status));
            if strcmpi(item.Status,'Passed'), badge.BackgroundColor = [0.04 0.46 0.25]; end
            if strcmpi(item.Status,'Failed'), badge.BackgroundColor = [0.76 0.13 0.18]; end
            if state.Integration
                info.Text = ['Output: ' char(item.OutputStatus)];
            else
                info.Text = 'Continuous verify';
            end
        end
        updateSignalChoices();
        updateOutputChoices();
        render();
    end

    function updateSignalChoices()
        names = strings(0,1);
        for n = 1:numel(state.ExcelInputs)
            if string(state.ExcelInputs(n).Name) == string(state.ExcelName)
                names = string(state.ExcelInputs(n).Signals(:));
                break
            end
        end
        state.CheckedSignals = intersect(state.CheckedSignals,names,'stable');
        inputNames = names;
        filterInputList(inputSearch.Value);
    end

    function filterInputList(query)
        rows = filterOutputSignals(inputNames,zeros(size(inputNames)),state.CheckedSignals,query);
        if ~isequal(inputList.Data,rows), inputList.Data = rows; end
        inputList.ColumnName = {'Plot',sprintf('Input Signals (Excel)  %d / %d',height(rows),numel(inputNames))};
    end

    function names = namesForOutput(caseName,excelName)
        names = strings(0,1);
        for n = 1:numel(state.ExcelOutputs)
            if strcmp(string(state.ExcelOutputs(n).Name),string(excelName))
                names = reshape(string(state.ExcelOutputs(n).Signals),[],1);
                break
            end
        end
        % If no workbook output rows are found, expose the expected
        % signals from the Signal Editor instead of a permanently empty list.
        if isempty(names) && ~isempty(caseName)
            [expected,~] = cachedScenario(caseName);
            for i=1:numel(expected)
                raw = string(expected(i).Name);
                if contains(lower(raw),'_exp')
                    names(end+1,1) = removeExpectedSuffix(raw); %#ok<AGROW>
                end
            end
            names = unique(names,'stable');
        end
        if isempty(names) && ~isempty(state.Results)
            idx = find(strcmp({state.Results.Name},caseName),1);
            if ~isempty(idx)
                names = unique(reshape(string({state.Results(idx).Signals.Name}),[],1),'stable');
            end
        end
    end

    function updateOutputChoices()
        v = view;
        names = namesForOutput(state.SelectedCase,state.ExcelName);
        state.OutputChoices = intersect(state.OutputChoices,names,'stable');
        outputNames = names;
        outputColors = outputRowColors(names,string(state.SelectedCase));
        filterOutputList(v.SignalSearch.Value);
    end

    function filterOutputList(query)
        % Keep plots, zoom, cursor and selections independent of the visible rows.
        list = view.SignalList;
        [rows,colors] = filterOutputSignals(outputNames,outputColors,state.OutputChoices,query);
        if ~isequal(list.Data,rows), list.Data = rows; end
        removeStyle(list);
        list.ColumnName = {'Plot',sprintf('Output Signals (Excel)  %d / %d',height(rows),numel(outputNames))};
        if any(colors < 0)
            addStyle(list,uistyle('BackgroundColor',[1.00 0.88 0.88]),'row',find(colors < 0));
        end
        if any(colors > 0)
            addStyle(list,uistyle('BackgroundColor',[0.87 0.97 0.88]),'row',find(colors > 0));
        end
    end

    function colors = outputRowColors(names,caseName)
        % Color every Excel output row independently of Plot selection.
        % Red: a sample fails its expected comparison. Green: all checked samples
        % match. Missing, ambiguous or unchecked waveforms stay neutral.
        colors = zeros(numel(names),1);
        try
            names = reshape(string(names),[],1);
            if isempty(names) || isempty(state.Results), return; end
            resultIndex = find(strcmp(string({state.Results.Name}),caseName),1);
            if isempty(resultIndex), return; end
            [expected,~,comparisons] = cachedScenario(caseName);
            if isempty(expected), return; end
            expected = expected(contains(lower(string({expected.Name})),"_exp"));
            paired = pairOutputs(state.Results(resultIndex).Signals,expected,comparisons,state.Integration,state.Tolerance,state.FloatingPaths);
            if isempty(paired), return; end
            [tStart,tEnd,hasTimeline] = scenarioInputTimeline(cachedScenario(caseName));
            for rowNumber = 1:numel(names)
                match = false(numel(paired),1);
                for signalNumber = 1:numel(paired)
                    match(signalNumber) = signalMatches(paired(signalNumber).Name,names(rowNumber));
                end
                % Never infer an outcome from an ambiguous signal match.
                if nnz(match) ~= 1, continue; end
                matched = paired(find(match,1));
                comparison = compareOutputWaveforms(matched,tStart,tEnd,hasTimeline);
                if comparison == "Different"
                    colors(rowNumber) = -1;
                elseif comparison == "Equal"
                    colors(rowNumber) = 1;
                end
            end
        catch styleError
            % A read or graphics error must not hide the signal choices.
            reportDataFailure('Color output signal rows',styleError);
        end
    end

    function chooseOutputSignal(evt)
        if isempty(evt.Indices) || evt.Indices(2) ~= 1 || isempty(evt.NewData), return; end
        setOutputSelection(evt.Indices(1),logical(evt.NewData));
    end

    function showOutputByName(evt)
        if size(evt.Indices,1) ~= 1 || evt.Indices(2) ~= 2, return; end
        setOutputSelection(evt.Indices(1),true);
    end

    function setOutputSelection(row,checked)
        list = view.SignalList;
        rows = list.Data;
        if row < 1 || row > height(rows), return; end
        rows.Selected(row) = checked;
        if ~isequal(list.Data.Selected,rows.Selected), list.Data = rows; end
        % A filtered row number is local to the table. Update only its full path.
        name = rows.Signal(row);
        if checked
            state.OutputChoices = unique([state.OutputChoices(:);name],'stable');
        else
            state.OutputChoices(state.OutputChoices == name) = [];
        end
        render();
    end

    function chooseSignal(evt)
        if isempty(evt.Indices) || evt.Indices(2) ~= 1 || isempty(evt.NewData), return; end
        row = evt.Indices(1);
        if row < 1 || row > height(inputList.Data), return; end
        name = inputList.Data.Signal(row);
        if evt.NewData
            state.CheckedSignals = unique([state.CheckedSignals(:);name],'stable');
        else
            state.CheckedSignals(state.CheckedSignals == name) = [];
        end
        render();
    end

    function render()
        % Never leave the viewer empty after a graphics or data error.
        v = view;
        v.Diagnostic.Text = 'Loading testcase signals...';
        drawnow limitrate;
        try
            renderSignals();
        catch issue
            v = view;
            v.CurrentSignals = [];
            v.Markers = {};
            v.Readouts = {};
            view = v;
            origin = 'unknown location';
            if ~isempty(issue.stack)
                origin = sprintf('%s (line %d)',issue.stack(1).name,issue.stack(1).line);
            end
            v.Diagnostic.Text = sprintf('Data error [%s]: %s',origin,issue.message);
            reportDataFailure("Render signals",issue);
            showMessage(v,sprintf('Data error [%s]: %s',origin,issue.message));
        end
    end

    function renderSignals()
        v = view;
        if dragState.Active, endZoomDrag(false); end
        previousFullX = v.FullXLim;
        previousX = [];
        if ~isempty(v.Axes) && isgraphics(v.Axes{1})
            previousX = xlim(v.Axes{1});
        end
        timeHost.Visible = 'off';
        delete(v.Scroll.Children);
        v.Traces = {}; v.Markers = {}; v.Readouts = {};
        v.CurrentSignals = [];
        v.Axes = {}; v.DataYLimits = zeros(0,2);
        v.FocusedAxis = 1; v.FullXLim = [0 1];
        v.Focus.Text = char(string(v.Pointer) + ' | plot 1');
        view = v;
        if isempty(state.SelectedCase) || (isempty(state.CheckedSignals) && isempty(state.OutputChoices))
            v.Cursor.Value = v.Cursor.Limits(1);
            v.CursorTime.Value = v.Cursor.Value;
            view.CursorValue = v.Cursor.Value;
        end
        if isempty(state.SelectedCase)
            v.Diagnostic.Text = 'No testcase selected.';
            showMessage(v,'Right-click a testcase and choose View Signals.');
            return
        end
        chosen = string(state.SelectedCase);
        if isempty(state.CheckedSignals) && isempty(state.OutputChoices)
            v.Diagnostic.Text = 'Select input or output signals to plot.';
            showMessage(v,'Tick signals in either table to display waveforms.');
            return
        end
        traces = cell(0,1);
        missingModelNames = strings(0,1);
        state.PlotDiagnostic = '';
        if ~isempty(state.CheckedSignals)
            [signals,diagnostic] = cachedScenario(chosen);
            state.PlotDiagnostic = diagnostic;
            if ~isempty(signals)
                signals = signals(~contains(lower(string({signals.Name})),"_exp"));
            end
            % Plot ONLY signals explicitly selected from Excel testcase rows.
            if ~isempty(signals)
                match = false(numel(signals),1);
                for k=1:numel(signals)
                    for j=1:numel(state.CheckedSignals)
                        if signalMatches(signals(k).Name,state.CheckedSignals(j))
                            match(k)=true; break
                        end
                    end
                end
                signals=signals(match);
            end
            traces = num2cell(signals(:));
        end
        idx = find(strcmp({state.Results.Name},chosen),1);
        if ~isempty(state.OutputChoices) && ~isempty(idx)
            [expected,diagnostic,comparisons] = cachedScenario(chosen);
            if ~isempty(expected)
                expected = expected(contains(lower(string({expected.Name})),"_exp"));
            end
            signals = pairOutputs(state.Results(idx).Signals,expected,comparisons,state.Integration,state.Tolerance,state.FloatingPaths);
            % Explain missing real Model output instead of presenting Expect
            % alone without stating that no comparison was possible.
            actualSignalNames = strings(0,1);
            if ~isempty(state.Results(idx).Signals)
                actualSignalNames = reshape(string({state.Results(idx).Signals.Name}),[],1);
            end
            outputDiagnostic = "";
            if isfield(state.Results,'Diagnostic')
                outputDiagnostic = string(state.Results(idx).Diagnostic);
            end
            missingModelNames = strings(0,1);
            for pairIndex=1:numel(signals)
                if isempty(signals(pairIndex).ModelTime)
                    missingModelNames(end+1,1) = string(signals(pairIndex).Name); %#ok<AGROW>
                end
            end
            if ~isempty(missingModelNames)
                state.PlotDiagnostic = "Model output not found for: " + ...
                    strjoin(missingModelNames,', ') + ...
                    ". Logged names: " + strjoin(actualSignalNames,', ') + ...
                    ". " + outputDiagnostic;
            else
                state.PlotDiagnostic = outputDiagnostic;
            end
            if isempty(signals) && ~isempty(state.Results(idx).Signals)
                actual = state.Results(idx).Signals;
                for m=1:numel(actual)
                    signals(end+1,1) = struct('Name',string(actual(m).Name), ...
                        'ModelTime',actual(m).Time,'ModelData',actual(m).Data, ...
                        'ExpectTime',[],'ExpectData',[], 'CompareTime',[], 'CompareData',[], ...
                        'Integration',state.Integration,'Window',[],'Tolerance',0); %#ok<AGROW>
                end
            end
            if strlength(string(diagnostic))>0
                state.PlotDiagnostic = string(state.PlotDiagnostic) + " | Scenario: " + string(diagnostic);
            end
            if ~isempty(signals)
                keepOutput = false(numel(signals),1);
                for i=1:numel(signals)
                    for j=1:numel(state.OutputChoices)
                        if signalMatches(signals(i).Name,state.OutputChoices(j))
                            keepOutput(i)=true; break
                        end
                    end
                end
                signals = signals(keepOutput);
            end
            traces = [traces;num2cell(signals(:))];
        elseif ~isempty(state.OutputChoices)
            state.PlotDiagnostic = 'No Run Test result for this testcase.';
        end
        if isempty(traces)
            msg = "No selected waveform available. " + string(state.PlotDiagnostic);
            v.Diagnostic.Text = char(msg);
            showMessage(v,char(msg));
            return
        end
        % Layout must explicitly contain one row per plot. Assigning a
        % child to row k in a 1-row grid can fail on some MATLAB releases.
        n = numel(traces);
        v.Scroll.RowHeight = repmat({minRowHeight},1,n);
        v.Scroll.ColumnWidth = {'1x'};

        plotted = 0;
        failures = strings(0,1);
        goodSignals = cell(0,1);
        endTime = 0;
        for k=1:n
            plotStep = 'initializing panel';
            p = [];
            try
                s = traces{k};
                prefix = "Output | ";
                if isfield(s,'Time'), prefix = "Input | "; end
                p = uipanel(v.Scroll,'BorderType','none','AutoResizeChildren','off', ...
                    'BackgroundColor',[1 1 1]);
                p.Layout.Row = plotted + 1;
                p.Layout.Column = 1;
                plotStep = 'creating axes';
                ax = uiaxes(p,'Units','pixels','FontSize',10,'Tag','SignalAxis');
                ax.NextPlot = 'add';
                % Keep vertical grid lines but draw tick labels only on the ruler.
                ax.XTickLabel = {};
                ax.XAxis.Exponent = 0;
                ax.TickLength = [0 0];
                titleText = char(prefix + string(s.Name));
                leaf = regexprep(char(s.Name),'^.*[./]','');
                if isfield(s,'Time'), kind = 'Input'; else, kind = 'Output'; end
                uilabel(p,'Text',kind,'Position',[26 3 48 19],'FontSize',10,'FontColor',[0.35 0.40 0.48]);
                caption = uilabel(p,'Text',leaf,'Tooltip',titleText,'WordWrap','on', ...
                    'FontSize',10,'FontWeight','bold','FontColor',ink);
                uiimage(p,'ImageSource',closeIcon,'Position',[3 3 20 20], ...
                    'ScaleMethod','fit','Tooltip',['Remove ' titleText], ...
                    'ImageClickedFcn',@(~,~) runDataAction("Remove waveform",@() removePlot(s)));
                p.SizeChangedFcn = @(src,~) alignAxis(src,ax,caption);
                alignAxis(p,ax,caption);
                ax.XGrid = 'on'; ax.YGrid = 'on';
                ax.GridColor = [0.78 0.81 0.85];
                ax.GridAlpha = 0.45;
                ax.Layer = 'bottom';
                ax.Toolbar.Visible = 'off';
                % Built-in axes pan/zoom can consume mouse gestures before
                % our drag-to-zoom callbacks, particularly on Output plots.
                disableDefaultInteractivity(ax);
                ax.ButtonDownFcn = @(~,evt) clickAxis(evt,ax);
                plotStep = 'plotting waveform';
                % Draw waveform data first. Optional comparison highlights or
                % cursor labels must NEVER prevent the actual output plot.
                dataY = zeros(0,1);
                if isfield(s,'Time')
                    [x,y] = scalarWaveform(s.Time,s.Data);
                    s.Time = x; s.Data = y;
                    trace = stairs(ax,x,y,'Color',[0.1 0.37 0.9],'LineWidth',1.5);
                    trace.ButtonDownFcn = @(~,~) clickAxis([],ax);
                    dataY = [dataY; double(y(:))];
                    endTime = max(endTime,max(x));
                else
                    hasModel = false; hasExpect = false;
                    if ~isempty(s.ModelTime) && ~isempty(s.ModelData)
                        [x,y] = scalarWaveform(s.ModelTime,s.ModelData);
                        s.ModelTime = x; s.ModelData = y;
                        trace = stairs(ax,x,y,'Color',[0.88 0.18 0.17],'LineWidth',1.5);
                        trace.ButtonDownFcn = @(~,~) clickAxis([],ax);
                        dataY = [dataY; double(y(:))];
                        endTime = max(endTime,max(x));
                        hasModel = true;
                    end
                    if ~isempty(s.ExpectTime) && ~isempty(s.ExpectData)
                        [x,y] = scalarWaveform(s.ExpectTime,s.ExpectData);
                        s.ExpectTime = x; s.ExpectData = y;
                        trace = stairs(ax,x,y,'Color',[0.57 0.25 0.75],'LineWidth',1.5);
                        trace.ButtonDownFcn = @(~,~) clickAxis([],ax);
                        dataY = [dataY; double(y(:))];
                        endTime = max(endTime,max(x));
                        hasExpect = true;
                    end
                    if ~hasModel && ~hasExpect
                        error('SimulinkTesting:NoOutputWaveform', ...
                            'Neither Model nor Expect has plottable samples.');
                    end
                    % A failed comparison overlay is nonfatal; keep both traces.
                    if hasModel && hasExpect
                        try
                            drawMatching(ax,s,@(~,~) clickAxis([],ax));
                        catch overlayError
                            reportDataFailure("Comparison overlay for " + string(s.Name),overlayError);
                        end
                    end
                end
                plotStep = 'creating cursor';
                fullY = paddedSignalY(dataY);
                ylim(ax,fullY);
                if ~isfield(s,'Time') && s.Integration && ~isempty(s.Window)
                    try
                        shadeVerification(ax,s,fullY);
                    catch shadeError
                        reportDataFailure("Verification intervals for " + string(s.Name),shadeError);
                    end
                end
                yl = ylim(ax);
                if any(~isfinite(yl)) || yl(1)==yl(2), yl = [0 1]; end
                marker = line(ax,[0 0],yl,'Color',[0.08 0.09 0.11],'Tag','TimeCursor', ...
                    'LineWidth',1,'HitTest','off','PickableParts','none');
                % Some MATLAB UIAxes versions reject text() on certain
                % signal types. Degrade gracefully: the waveform remains.
                readout = {[],[]};
                try
                    plotStep = 'creating value labels';
                    if isfield(s,'Time')
                        readout{1} = cursorValueLabel(ax,[0.10 0.37 0.90],'bottom');
                    else
                        % Same in-axes cursor readouts as Input: Model red,
                        % Expect purple. Place opposite sides of the point.
                        readout{1} = cursorValueLabel(ax,[0.88 0.18 0.17],'bottom');
                        readout{2} = cursorValueLabel(ax,[0.57 0.25 0.75],'top');
                    end
                catch labelError
                    reportDataFailure("Cursor label for " + string(s.Name),labelError);
                    readout = {[],[]};
                end
                v.Axes{end+1} = ax;
                v.DataYLimits(end+1,:) = fullY;
                v.Markers{end+1} = marker;
                v.Readouts{end+1} = readout;
                goodSignals{end+1,1} = s; %#ok<AGROW>
                plotted = plotted + 1;
            catch plotError
                if exist('s','var') && isfield(s,'Name')
                    signalName = string(s.Name);
                else
                    signalName = "Signal " + string(k);
                end
                reportDataFailure("Plot " + signalName + " for " + string(chosen) + ...
                    " (" + string(plotStep) + ")",plotError);
                where = "";
                if ~isempty(plotError.stack)
                    where = " [" + string(plotError.stack(1).name) + ...
                        " line " + string(plotError.stack(1).line) + "]";
                end
                failures(end+1,1) = signalName + " (" + plotStep + "): " + ...
                    string(plotError.message) + where; %#ok<AGROW>
                if exist('p','var') && isvalid(p), delete(p); end
                % The next successful signal should use the next free row.
            end
        end
        v.CurrentSignals = goodSignals;
        view = v;
        if plotted==0
            msg = 'Signals were decoded but none could be plotted.';
            if ~isempty(failures), msg = msg + ' ' + strjoin(failures,' | '); end
            v.Diagnostic.Text = char(msg);
            showMessage(v,char(msg));
            return
        end
        % Input and Output use the SAME scenario-input timeline for the
        % selected testcase. Output must not derive its slider duration from
        % Expect/Model logging (which may start/end at different times).
        [inputStart,inputEnd,hasInputTimeline] = scenarioInputTimeline(cachedScenario(chosen));
        if hasInputTimeline
            plotStart = inputStart;
            plotEnd = inputEnd;
        else
            % Older projects without input samples: preserve the plotted
            % signal duration rather than inventing scenario time data.
            plotStart = 0;
            plotEnd = max(endTime,1e-9);
        end
        if plotEnd <= plotStart
            plotEnd = plotStart + max(validSampleTime(state.SampleTime),1e-9);
        end
        v.FullXLim = [plotStart plotEnd];
        v.FocusedAxis = 1;
        v.Focus.Text = sprintf('%s | plot 1/%d',char(v.Pointer),plotted);
        view = v;
        sizeStack();
        timeHost.Visible = 'on';
        alignTimeAxis();
        if ~isempty(previousX) && previousX(1) >= plotStart && previousX(2) <= plotEnd && ...
                ~isequal(previousX,previousFullX)
            setSharedX(previousX);
        else
            setSharedX(v.FullXLim);
        end
        v.Cursor.Limits = [plotStart plotEnd];

        if ~isempty(failures)
            v.Diagnostic.Text = sprintf('%d/%d signal(s) displayed. Plot errors: %s', ...
                plotted,n,char(strjoin(failures,' | ')));
        else
            v.Diagnostic.Text = sprintf('%d signal(s) displayed for %s.', ...
                plotted,char(chosen));
        end
        if ~isempty(missingModelNames)
            v.Diagnostic.Text = char("Model signal missing (not a valid comparison). " + string(state.PlotDiagnostic));
        elseif strlength(string(state.PlotDiagnostic)) > 0
            v.Diagnostic.Text = char(string(v.Diagnostic.Text) + " | " + string(state.PlotDiagnostic));
        end
        try
            changeCursor(v.CursorValue);
        catch cursorError
            v.Diagnostic.Text = [v.Diagnostic.Text ' | Cursor: ' cursorError.message];
            reportDataFailure('Update plot cursor',cursorError);
        end
    end

    function sizeStack()
        count = numel(view.Axes);
        if count == 0 || ~isvalid(view.Axes{1}), return; end
        % Fill spare height for a few plots and scroll only below the minimum.
        if stackHost.Position(4) >= minRowHeight * count
            heights = repmat({'1x'},1,count);
        else
            heights = repmat({minRowHeight},1,count);
        end
        if ~isequal(scroll.RowHeight,heights), scroll.RowHeight = heights; end
        alignTimeAxis();
    end

    function alignAxis(panel,ax,caption)
        if ~isvalid(ax) || ~isvalid(caption), return; end
        bounds = panel.Position;
        labelWidth = min(126,max(64,round(0.16*bounds(3))));
        caption.Position = [4 22 labelWidth-5 max(1,bounds(4)-24)];
        left = labelWidth + 52;
        % No top/bottom insets: cursor segments meet at the row boundaries.
        ax.InnerPosition = [left 1 max(1,bounds(3)-left-26) max(1,bounds(4))];
        alignTimeAxis();
    end

    function alignTimeAxis()
        if isempty(view.Axes) || ~isvalid(view.Axes{1}) || ~isvalid(timeAxis), return; end
        % Measure the real plot width after any vertical scrollbar appears.
        pos = view.Axes{1}.InnerPosition;
        target = [pos(1) 32 pos(3) 1];
        if ~isequal(timeAxis.InnerPosition,target), timeAxis.InnerPosition = target; end
    end

    function showMessage(v,message)
        timeHost.Visible = 'off';
        delete(v.Scroll.Children);
        v.Scroll.RowHeight = {'1x'};
        v.Scroll.ColumnWidth = {'1x'};
        uilabel(v.Scroll,'Text',char(message),'WordWrap','on', ...
            'VerticalAlignment','top');
    end

    function clickAxis(evt,ax)
        try
            selectAxis(ax);
            v = view;
            if strcmp(v.Pointer,'Cursor')
                if ~isempty(evt) && isprop(evt,'IntersectionPoint')
                    point = evt.IntersectionPoint;
                else
                    point = ax.CurrentPoint(1,:);
                end
                changeCursor(point(1));
            else
                startZoomDrag(ax);
            end
        catch issue
            reportDataFailure('Handle plot click',issue);
        end
    end

    function selectAxis(ax)
        v = view;
        for index = 1:numel(v.Axes)
            if isgraphics(v.Axes{index}) && isequal(v.Axes{index},ax)
                v.FocusedAxis = index;
                v.Focus.Text = sprintf('%s | plot %d/%d',char(v.Pointer), ...
                    index,numel(v.Axes));
                view = v;
                return
            end
        end
    end

    function changePointerMode(pointer)
        if dragState.Active, endZoomDrag(false); end
        v = view;
        v.Pointer = char(pointer);
        v.Focus.Text = sprintf('%s | plot %d/%d',char(pointer), ...
            v.FocusedAxis,max(1,numel(v.Axes)));
        view = v;
    end

    function startZoomDrag(ax)
        if dragState.Active, endZoomDrag(false); end
        if ~isgraphics(ax), return; end
        point = ax.CurrentPoint(1,1:2);
        if any(~isfinite(point)), return; end
        pointer = view.Pointer;
        if strcmp(pointer,'Cursor'), return; end
        % Clamp to the currently visible plot. The preview is a patch with
        % mouse hit-testing disabled so it cannot steal the drag events.
        point = clipPointToAxes(ax,point);
        rect = patch(ax, ...
            'XData',point(1)*ones(1,4), 'YData',point(2)*ones(1,4), ...
            'FaceColor',[0.23 0.47 0.95],'FaceAlpha',0.13, ...
            'EdgeColor',[0.14 0.33 0.78],'LineWidth',1.1, ...
            'HitTest','off','PickableParts','none');
        dragState.Active = true;
        dragState.Axis = ax;
        dragState.Start = point;
        dragState.Rectangle = rect;
        dragState.MotionCallback = viewerFigure.WindowButtonMotionFcn;
        dragState.UpCallback = viewerFigure.WindowButtonUpFcn;
        viewerFigure.WindowButtonMotionFcn = @moveZoomDrag;
        viewerFigure.WindowButtonUpFcn = @(~,~) endZoomDrag(true);
        moveZoomDrag();
    end

    function moveZoomDrag(varargin)
        if ~dragState.Active || ~isgraphics(dragState.Axis), return; end
        ax = dragState.Axis;
        point = clipPointToAxes(ax,ax.CurrentPoint(1,1:2));
        if any(~isfinite(point)), return; end
        a = dragState.Start;
        x = sort([a(1),point(1)]);
        y = sort([a(2),point(2)]);
        pointer = view.Pointer;
        if strcmp(pointer,'Zoom Time'), y = ylim(ax); end
        if strcmp(pointer,'Zoom Y'), x = xlim(ax); end
        if isgraphics(dragState.Rectangle)
            dragState.Rectangle.XData = [x(1) x(2) x(2) x(1)];
            dragState.Rectangle.YData = [y(1) y(1) y(2) y(2)];
        end
    end

    function endZoomDrag(apply)
        if ~dragState.Active, return; end
        % Always restore the app's original handlers, even on invalid drag.
        viewerFigure.WindowButtonMotionFcn = dragState.MotionCallback;
        viewerFigure.WindowButtonUpFcn = dragState.UpCallback;
        ax = dragState.Axis;
        startPoint = dragState.Start;
        rect = dragState.Rectangle;
        dragState.Active = false;
        if isgraphics(rect), delete(rect); end
        if ~apply || ~isgraphics(ax), return; end
        point = clipPointToAxes(ax,ax.CurrentPoint(1,1:2));
        if any(~isfinite(point)), return; end
        pointer = view.Pointer;
        dx = abs(point(1)-startPoint(1));
        dy = abs(point(2)-startPoint(2));
        % Ignore clicks/no-movement and avoid axis limits collapsing to zero.
        % Require ~1% of the displayed axis extent in each selected axis.
        xSpan = diff(xlim(ax)); ySpan = diff(ylim(ax));
        zoomX = ~strcmp(pointer,'Zoom Y');
        zoomY = ~strcmp(pointer,'Zoom Time');
        if (zoomX && dx < xSpan*0.01) || (zoomY && dy < ySpan*0.01)
            return
        end
        if zoomX
            setSharedX(sort([startPoint(1),point(1)]));
        end
        if zoomY
            ylim(ax,sort([startPoint(2),point(2)]));
        end
        refreshZoomCursors();
    end

    function fitView(dimension)
        if dragState.Active, endZoomDrag(false); end
        v = view;
        if isempty(v.Axes), return; end
        if strcmp(dimension,'all') || strcmp(dimension,'x')
            setSharedX(v.FullXLim);
        end
        if strcmp(dimension,'all')
            for index = 1:numel(v.Axes)
                if isgraphics(v.Axes{index})
                    ylim(v.Axes{index},v.DataYLimits(index,:));
                end
            end
        elseif strcmp(dimension,'y')
            index = min(max(1,v.FocusedAxis),numel(v.Axes));
            if isgraphics(v.Axes{index})
                ylim(v.Axes{index},v.DataYLimits(index,:));
            end
        end
        refreshZoomCursors();
    end

    function handleZoomKey(src,evt)
        % Same Fit shortcuts shown in the user's Simulink Data Inspector.
        try
            key = lower(char(evt.Key));
            modifiers = string(evt.Modifier);
            ctrlAlt = any(strcmpi(modifiers,'control')) && ...
                any(strcmpi(modifiers,'alt'));
            if ~isgraphics(parent) || strcmp(parent.Visible,'off') || isempty(view.Axes)
                if isa(priorKeyHandler,'function_handle'), priorKeyHandler(src,evt); end
                return
            end
            if isprop(src,'CurrentObject') && (isequal(src.CurrentObject,signalSearch) || ...
                    isequal(src.CurrentObject,inputSearch)), return; end
            if strcmp(key,'space') && isempty(modifiers)
                fitView('all'); return
            elseif ctrlAlt && strcmp(key,'t')
                fitView('x'); return
            elseif ctrlAlt && strcmp(key,'y')
                fitView('y'); return
            elseif strcmp(key,'escape') && dragState.Active
                endZoomDrag(false); return
            end
        catch issue
            reportDataFailure('Handle plot keyboard shortcut',issue);
        end
        % Do not suppress unrelated shortcuts from the parent application.
        if isa(priorKeyHandler,'function_handle')
            priorKeyHandler(src,evt);
        end
    end

    function changeZoom(kind)
        v = view;
        if isempty(v.Axes), return; end
        selected = min(max(1,v.FocusedAxis),numel(v.Axes));
        if ~isgraphics(v.Axes{selected}), return; end
        if strcmp(kind,'in') || strcmp(kind,'out') || strcmp(kind,'time')
            limits = xlim(v.Axes{selected});
            factor = 0.5;
            if strcmp(kind,'out'), factor = 2; end
            centered = v.CursorValue;
            newX = scaleXWithin(limits,v.FullXLim,centered,factor, ...
                validSampleTime(state.SampleTime));
            setSharedX(newX);
        end
        if strcmp(kind,'in') || strcmp(kind,'out') || strcmp(kind,'y')
            ax = v.Axes{selected};
            factor = 0.5;
            if strcmp(kind,'out'), factor = 2; end
            currentY = ylim(ax);
            centerY = mean(currentY);
            halfSpan = max(diff(currentY)*factor/2, ...
                max(abs(centerY),1)*1e-12);
            ylim(ax,[centerY-halfSpan centerY+halfSpan]);
        end
        refreshZoomCursors();
    end

    function setSharedX(limits)
        v = view;
        xlim(timeAxis,limits);
        for index = 1:numel(v.Axes)
            if isgraphics(v.Axes{index})
                xlim(v.Axes{index},limits);
            end
        end
    end

    function refreshZoomCursors()
        % Resizing axes must also resize the visible cursor line and its
        % readouts. Do not change the global cursor slider's time range.
        v = view;
        for index = 1:numel(v.Markers)
            if isgraphics(v.Markers{index}) && isgraphics(v.Axes{index})
                v.Markers{index}.YData = ylim(v.Axes{index});
            end
        end
        changeCursor(v.CursorValue);
    end

    function sliderChanging(evt)
        % MathWorks: Slider.Value is NOT updated during ValueChangingFcn.
        % Never assign Slider.Value here, or the thumb can jump to its old
        % position (typically the start of the testcase, t=0).
        try
            changeCursor(evt.Value,false);
        catch failure
            reportDataFailure('Move plot cursor',failure);
        end
    end

    function sliderChanged(src,evt)
        % Commit only on mouse release. The event's Value reflects the
        % user's final thumb position even if src.Value was temporarily stale.
        t = double(src.Value);
        try
            if isprop(evt,'Value') && isscalar(evt.Value) && isfinite(evt.Value)
                t = double(evt.Value);
            end
        catch failure
            reportDataFailure('Read cursor slider value',failure);
        end
        try
            changeCursor(t,true);
        catch failure
            reportDataFailure('Set plot cursor',failure);
        end
    end

    function changeCursor(t,commitSlider)
        % Snap the indicator/readouts to the same fundamental sample grid.
        % Intermediate slider events only move the plot indicator and text;
        % they must not write back to the slider being dragged.
        if nargin < 2, commitSlider = true; end
        v = view;
        if ~isscalar(t) || ~isnumeric(t) || ~isfinite(t), return; end
        t = min(max(double(t),v.Cursor.Limits(1)),v.Cursor.Limits(2));
        t = alignTimeToSample(t,v.Cursor.Limits,state.SampleTime);
        t = min(max(t,v.Cursor.Limits(1)),v.Cursor.Limits(2));
        v.CursorValue = t;
        view = v;
        if commitSlider
            v.Cursor.Value = t;
        end
        v.CursorTime.Value = t;
        if isempty(v.CurrentSignals), return; end
        for k = 1:numel(v.Markers)
            if ~isvalid(v.Markers{k}), continue; end
            marker = v.Markers{k};
            marker.XData = [t t];
            s = v.CurrentSignals{k};
            tags = v.Readouts{k};
            if isfield(s,'Time')
                value = sampleAt(s.Time,s.Data,t);
                moveValueTag(tags{1},t,value,'%.9g');
            else
                actual = sampleAt(s.ModelTime,s.ModelData,t);
                expected = sampleAt(s.ExpectTime,s.ExpectData,t);
                moveValueTag(tags{1},t,actual,'Model: %.9g');
                moveValueTag(tags{2},t,expected,'Expect: %.9g');
            end
        end
    end
end

function result = clipPointToAxes(ax,point)
% Prevent mouse release outside the plot from producing invalid limits.
xl = xlim(ax); yl = ylim(ax);
result = [min(max(point(1),xl(1)),xl(2)), ...
          min(max(point(2),yl(1)),yl(2))];
end

function [tStart,tEnd,found] = scenarioInputTimeline(signals)
% Use scenario INPUT time samples for both Input and Output of the same
% testcase; Expected output and SDI logs must not change cursor duration.
tStart = 0;
tEnd = 0;
found = false;
try
    if isempty(signals), return; end
    names = string({signals.Name});
    signals = signals(~contains(lower(names),"_exp"));
    for k=1:numel(signals)
        times = double(signals(k).Time(:));
        times = times(isfinite(times));
        if isempty(times), continue; end
        if ~found
            tStart = min(times);
            tEnd = max(times);
            found = true;
        else
            tStart = min(tStart,min(times));
            tEnd = max(tEnd,max(times));
        end
    end
catch
    % Keep caller's plotting-data fallback when scenario is unreadable.
end
end

function step = validSampleTime(sampleTime)
step = 0;
if isnumeric(sampleTime) && isscalar(sampleTime) && ...
        isfinite(sampleTime) && sampleTime > 0
    step = double(sampleTime);
end
end

function t = alignTimeToSample(t,limits,sampleTime)
% Snap to the SAME fundamental discrete sample grid for all plots.
step = validSampleTime(sampleTime);
if step <= 0, return; end
base = double(limits(1));
last = double(limits(2));
nMax = max(0,floor((last-base)/step + 1e-9));
n = min(nMax,max(0,round((double(t)-base)/step)));
t = base + n*step;
end

function updateReadoutLabel(label,caption,value)
if isempty(label) || ~isvalid(label), return; end
if ~isscalar(value) || ~isfinite(value)
    label.Text = [caption ': --'];
else
    label.Text = sprintf('%s: %.9g',caption,double(value));
end
end

function name = removeExpectedSuffix(raw)
name = regexprep(char(string(raw)),'_Exp(?:_\d+)?(?=\.|$)','');
name = string(name);
name = replace(name,'.Exp.','.');
end

function h = cursorValueLabel(ax,color,verticalAlign)
% Create an explicitly scalar text object. Never use empty text/positions:
% on some MATLAB releases those are expanded to 0-element arrays.
h = text(ax,0,0,' ', ...
    'Color',color,'BackgroundColor',[1 1 1], ...
    'Margin',2,'FontSize',10,'FontWeight','bold', ...
    'VerticalAlignment',verticalAlign,'Interpreter','none', ...
    'HitTest','off','PickableParts','none');
end

function [x,y] = scalarWaveform(t,d)
% Normalize numeric, logical and enum values to one scalar per sample.
% Reject matrix/vector-valued leaves instead of passing incompatible
% dimensions into stairs/text graphics (which can trigger cryptic errors).
x = double(t(:));
if isnumeric(d) || islogical(d)
    y = double(d);
elseif isenum(d)
    y = double(d);
else
    error('SimulinkTesting:UnsupportedWaveform', ...
        'Unsupported waveform class: %s',class(d));
end
if ~isvector(y)
    if size(y,1)==numel(x) && size(y,2)==1
        y = y(:,1);
    else
        error('SimulinkTesting:VectorSignal', ...
            'Signal contains %s data rather than scalar samples; select a bus leaf.',mat2str(size(y)));
    end
end
y = y(:);
if numel(x)~=numel(y) || isempty(x)
    error('SimulinkTesting:WaveformSize', ...
        'Time has %d samples but signal has %d.',numel(x),numel(y));
end
valid = isfinite(x) & isfinite(y);
x = x(valid); y = y(valid);
if isempty(x)
    error('SimulinkTesting:EmptyWaveform','No finite time/value samples are available.');
end
[x,idx] = unique(x,'last'); y=y(idx);
end

function moveValueTag(tag,t,value,formatStr)
% Display one scalar sample beside the vertical cursor, not below a plot.
if isempty(tag) || ~isvalid(tag), return; end
if ~isscalar(value) || ~isfinite(value)
    tag.String = '';
    return
end
% Place labels inside the axes when the cursor approaches the right edge.
ax = ancestor(tag,'axes');
if ~isempty(ax) && isvalid(ax)
    % Keep both readouts visible on short rows without moving the trace.
    lim = ax.YLim;
    inset = min(0.40,18/max(1,ax.InnerPosition(4))) * diff(lim);
    y = min(max(double(value),lim(1)+inset),lim(2)-inset);
    span = diff(ax.XLim);
    if t < ax.XLim(1) || t > ax.XLim(2)
        tag.String = '';
        return
    end
    gap = 4*span/max(1,ax.InnerPosition(3));
    if span > 0 && t > ax.XLim(1) + 0.82*span
        tag.HorizontalAlignment = 'right';
        gap = -gap;
    else
        tag.HorizontalAlignment = 'left';
    end
    tag.Position = [double(t)+gap y 0];
end
tag.String = sprintf(formatStr,double(value));
end

function [signals, diagnostic, comparisons, readFailure] = readScenario(file,name)
readFailure = [];
comparisons = [];
signals = struct('Name',{},'Time',{},'Data',{});
diagnostic = '';
if ~isfile(file)
    diagnostic = ['Scenario MAT file not found: ' char(file)];
    return
end
try
    vars = whos('-file',file);
    available = string({vars.name});
    found = find(strcmp(available,string(name)),1);
    if isempty(found)
        diagnostic = ['Scenario "' char(name) '" not found in MAT file.'];
        return
    end
    mat = load(file,char(name));
    data = mat.(char(name));
    if ~isa(data,'Simulink.SimulationData.Dataset')
        diagnostic = ['Scenario is ' class(data) ', not a Dataset.'];
        return
    end
    % Dataset elements can be raw structs (not Signal objects); defer
    % naming and nested bus traversal to flattenTestSignals.
    [comparisons, events] = outputComparisonSignals(data);
    if ~isempty(comparisons) || ~isempty(events)
        data = removeElement(data,[comparisons.Index, events.Index]);
    end
    for k = 1:numel(comparisons)
        comparisons(k).Window = [];
        for event = events
            if event.IsWindow && event.Bus == comparisons(k).Bus && event.Signal == comparisons(k).Signal
                comparisons(k).Window = event.Track;
                break
            end
        end
    end
    signals = flattenTestSignals(data,"");
    if isempty(signals)
        diagnostic = 'Scenario contains no scalar numeric signal leaves.';
    end
catch failure
    diagnostic = failure.message;
    readFailure = failure;
end
end

function paired = pairOutputs(actual,expected,comparisons,integration,tolerance,floatingPaths)
%PAIROUTPUTS Pair verified Signal Editor *_Exp signals with logged outputs.
% Use normalized char paths; never use string == '.' as a character-index
% operation (that triggered the previous extractAfter/graphics-like error).
paired = struct('Name',{},'ModelTime',{},'ModelData',{},'ExpectTime',{},'ExpectData',{},'CompareTime',{},'CompareData',{}, ...
    'Integration',{},'Window',{},'Tolerance',{});
if isempty(expected), return; end
actualNames = strings(numel(actual),1);
for j=1:numel(actual)
    actualNames(j) = normalizeOutputPath(actual(j).Name);
end
% Some SDI releases name the bus by its Model block port rather than its bus type.
% A leaf fallback requires a unique leaf on both sides of the pairing.
expectedLeaves = regexprep(string({expected.Name}), '^.*[./]', '');
actualLeaves = regexprep(actualNames, '^.*[.]', '');
for i=1:numel(expected)
    displayName = removeExpectedSuffix(expected(i).Name);
    target = normalizeOutputPath(displayName);
    matches = find(strcmpi(actualNames,target));
    if isempty(matches)
        % SDI frequently prepends the logged bus, Model, or Outport names.
        % Only match a full suffix path and only if it is unambiguous.
        matches = find(endsWith(actualNames,"."+target,'IgnoreCase',true));
    end
    if isempty(matches) && nnz(strcmpi(expectedLeaves,expectedLeaves(i))) == 1
        matches = find(strcmpi(actualLeaves,expectedLeaves(i)));
    end
    if numel(matches)~=1
        t=[]; d=[]; % No unambiguous model output: show Expect only.
    else
        t=actual(matches).Time; d=actual(matches).Data;
    end
    compareTime = [];
    compareData = [];
    window = [];
    name = regexprep(string(expected(i).Name), '\(\d+\)$', '');
    signalTolerance = 0;
    for j = 1:numel(comparisons)
        path = comparisons(j).Bus + "." + comparisons(j).Signal;
        if name == path || endsWith(name, "." + path)
            compareTime = comparisons(j).Track.Time;
            compareData = comparisons(j).Track.Data;
            window = comparisons(j).Window;
            if any(floatingPaths == path), signalTolerance = tolerance; end
            break
        end
    end
    paired(end+1,1) = struct('Name',displayName, ...
        'ModelTime',t,'ModelData',d, ...
        'ExpectTime',expected(i).Time, 'ExpectData',expected(i).Data, ...
        'CompareTime',compareTime, 'CompareData',compareData, ...
        'Integration',integration,'Window',window,'Tolerance',signalTolerance); %#ok<AGROW>
end
end

function result = compareOutputWaveforms(pair,tStart,tEnd,hasTimeline)
%COMPAREOUTPUTWAVEFORMS Compare two discrete step signals in time order.
% Use the scenario's operator at each recorded sample. These colors are
% a waveform diagnostic; the testcase verdict comes from Test Manager.
result = "Unknown";
if isempty(pair.ModelTime) || isempty(pair.ModelData) || ...
        isempty(pair.ExpectTime) || isempty(pair.ExpectData)
    return
end
try
    [modelTime,modelData] = scalarWaveform(pair.ModelTime,pair.ModelData);
    [expectTime,expectData] = scalarWaveform(pair.ExpectTime,pair.ExpectData);
catch
    return
end
if isempty(modelTime) || isempty(expectTime), return; end
if ~hasTimeline
    % Without scenario inputs, compare the overlapping logged interval.
    tStart = max(modelTime(1),expectTime(1));
    tEnd = min(modelTime(end),expectTime(end));
end
if ~isfinite(tStart) || ~isfinite(tEnd) || tEnd < tStart, return; end
if ~pair.Integration && (modelTime(1) > tStart + 1e-10 || expectTime(1) > tStart + 1e-10)
    % A missing prefix must not be marked as equal.
    return
end
windowTimes = [];
if pair.Integration && ~isempty(pair.Window)
    windowTimes = pair.Window.Time(:);
end
checkTimes = unique([tStart; tEnd; ...
    modelTime(modelTime>=tStart & modelTime<=tEnd); ...
    expectTime(expectTime>=tStart & expectTime<=tEnd); ...
    pair.CompareTime(pair.CompareTime>=tStart & pair.CompareTime<=tEnd); ...
    windowTimes(windowTimes>=tStart & windowTimes<=tEnd)]);
% Guard against an unexpectedly massive logging dataset.
if isempty(checkTimes) || numel(checkTimes)>200000, return; end
mode = comparisonModeAt(pair,checkTimes);
active = mode ~= 0;
if ~any(active), return; end
query = checkTimes(active);
modelValue = samplesAt(modelTime,modelData,query);
expectValue = samplesAt(expectTime,expectData,query);
finite = isfinite(modelValue) & isfinite(expectValue);
if pair.Integration
    finite = finite & query <= modelTime(end) + 1e-10;
end
matched = matchesExpected(modelValue,expectValue,mode(active),pair.Tolerance);
firstProblem = find(~finite | ~matched,1);
if isempty(firstProblem)
    result = "Equal";
elseif finite(firstProblem)
    result = "Different";
end
end

function name = normalizeOutputPath(raw)
% Normalize bus hierarchy and SDI path separators; keep full leaf identity.
name = replace(string(raw),"/",".");
name = strrep(name,char(92),".");
name = regexprep(char(name),'\.+','.');
name = string(regexprep(name,'^\.|\.$',''));
end

function shadeVerification(ax,s,limits)
% Combine adjacent checked intervals in one noninteractive patch per axis.
t = s.Window.Time(:);
active = comparisonModeAt(s,t) ~= 0;
edges = diff([false;active;false]);
first = find(edges == 1);
last = find(edges == -1);
if isempty(first), return; end
left = reshape(t(first),1,[]);
right = reshape(t(min(last,numel(t))),1,[]);
x = [left;right;right;left];
y = repmat(reshape(limits([1 1 2 2]),4,1),1,numel(left));
band = patch(ax,'XData',x,'YData',y,'FaceColor',[0.35 0.88 0.46], ...
    'FaceAlpha',0.18,'EdgeColor','none','HitTest','off','PickableParts','none', ...
    'Tag','VerificationIntervals');
children = ax.Children;
ax.Children = [children(children ~= band);band];
% A checkpoint at the last plotted time has no visible span to its right.
if ~isempty(s.ExpectTime) && left(end) == max(s.ExpectTime)
    line(ax,[left(end) left(end)],limits,'Color',[0.26 0.72 0.35], ...
        'LineStyle',':','HitTest','off','PickableParts','none');
end
end

function drawMatching(ax,s,onClick)
if isempty(s.ModelTime) || isempty(s.ExpectTime), return; end
% In Integration verify, leave unchecked waveform segments uncolored.
windowTimes = [];
if s.Integration && ~isempty(s.Window)
    windowTimes = s.Window.Time(:);
end
t = unique([s.ModelTime(:);s.ExpectTime(:);s.CompareTime(:);windowTimes]);
t = t(isfinite(t) & t >= min(s.ModelTime) & t <= max(s.ModelTime));
if isempty(t), return; end
a = samplesAt(s.ModelTime,s.ModelData,t);
b = samplesAt(s.ExpectTime,s.ExpectData,t);
mode = comparisonModeAt(s,t);
if ~s.Integration, mode(mode == 0) = 1; end
matched = isfinite(a) & isfinite(b) & matchesExpected(a,b,mode,s.Tolerance);
if ~any(matched), return; end

% Collapse constant runs before constructing the staircase. Each interval
% holds the left sample; join the jump only when both samples pass.
keep = [true; diff(matched) ~= 0 | (matched(2:end) & diff(a) ~= 0)];
keep(end) = true;
t = t(keep); a = a(keep); matched = matched(keep);
left = reshape(find(matched(1:end-1)),[],1);
right = left + 1;
jump = a(right);
jump(~matched(right)) = NaN;
x = [t(left).'; t(right).'; t(right).'];
y = [a(left).'; a(left).'; jump.'];
% Break the line after every inactive interval.
x = reshape(x,[],1); y = reshape(y,[],1);
if matched(end)
    x(end+1,1) = t(end);
    y(end+1,1) = a(end);
end
trace = line(ax,x,y,'Color',[0.12 0.66 0.30], ...
    'LineWidth',2.4,'HitTest','on', ...
    'PickableParts','visible','ButtonDownFcn',onClick);
if matched(end)
    trace.Marker = '.';
    trace.MarkerIndices = numel(x);
end
end

function mode = comparisonModeAt(pair,time)
mode = ones(size(time));
if ~isempty(pair.CompareTime)
    mode = samplesAt(pair.CompareTime,pair.CompareData,time);
end
if pair.Integration
    if isempty(pair.Window)
        mode(:) = 0;
    else
        enabled = samplesAt(pair.Window.Time,pair.Window.Data,time);
        mode(~(enabled >= pair.Integration)) = 0;
    end
end
end

function matched = matchesExpected(actual,expected,mode,tolerance)
equal = actual == expected | abs(actual-expected) <= tolerance;
matched = (mode == 1 & equal) | ...
    (mode == 2 & actual > expected) | ...
    (mode == 3 & actual < expected) | ...
    (mode == 4 & ~equal);
end

function values = samplesAt(time,data,query)
values = NaN(size(query));
if isempty(time) || isempty(data), return; end
% Preserve the last sample at a repeated timestamp and hold the final value.
finiteIndices = find(isfinite(time(:)));
[edges,indices] = unique(double(time(finiteIndices)), 'last');
if isempty(edges), return; end
positions = discretize(query + 4*eps(abs(query)),[edges(:); Inf]);
valid = ~isnan(positions);
source = finiteIndices(indices(positions(valid)));
valid(valid) = source <= numel(data);
values(valid) = double(data(source(source <= numel(data))));
end

function v = sampleAt(t,y,at)
v = NaN;
if isempty(t) || isempty(y), return; end
% CurrentSignals contains the same sorted samples passed to stairs.
limit = at + 4*eps(abs(at));
lo = 1;
hi = numel(t);
while lo <= hi
    mid = floor((lo+hi)/2);
    if t(mid) <= limit
        lo = mid+1;
    else
        hi = mid-1;
    end
end
if hi > 0, v = y(hi); end
end

function yes = signalMatches(datasetName,excelName)
% Match by bus + leaf path; do not match unrelated leaves sharing a name.
a = lower(replace(string(datasetName),"/","."));
b = lower(replace(string(excelName),"/","."));
yes = a == b || endsWith(a,"."+b);
% Some generated datasets add Input or Signal prefixes; only full path suffix.
end

function limits = paddedSignalY(values)
% Fit only numeric waveform samples, excluding cursor lines and tags.
values = double(values(:));
values = values(isfinite(values));
if isempty(values)
    limits = [0 1]; return
end
lo = min(values); hi = max(values);
span = hi-lo;
if span <= 0
    span = max(abs(lo)*0.1,1);
end
pad = span*0.06;
limits = [lo-pad hi+pad];
end

function limits = scaleXWithin(current,full,center,factor,sampleStep)
% Keep time zoom synchronized and constrained to the testcase timeline.
full = double(full(:)');
current = double(current(:)');
if any(~isfinite([full current])) || full(2)<=full(1)
    limits = full; return
end
fullSpan = diff(full);
minSpan = max(min(sampleStep,fullSpan),fullSpan*1e-9);
newSpan = min(fullSpan,max(minSpan,diff(current)*factor));
center = min(max(center,full(1)),full(2));
left = max(full(1),min(center-newSpan/2,full(2)-newSpan));
limits = [left left+newSpan];
end
