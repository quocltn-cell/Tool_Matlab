function app = BusHarnessApp()
%BUSHARNESSAPP Open the graphical interface for the Excel-to-harness workflow.
%   Put BusHarnessApp.m and createBusTestHarness.m on the MATLAB path.
%   Open the MATLAB project containing the model and data dictionary first.
%   app = BusHarnessApp() returns the app figure handle.

iconFolder = fullfile(fileparts(mfilename('fullpath')),'icons');
navy = [0.08 0.16 0.26];
blue = [0.10 0.32 0.60];
paper = [0.96 0.97 0.99];
muted = [0.30 0.36 0.45];
lastInfo = [];
busy = false;
restartTimer = [];
restartFile = '';
restartState = false;
restartError = '';
runMonitorTimer = [];
runMonitorStarted = [];
runMonitorHarness = '';
runMonitorLastState = '';
runMonitorRunning = false;
runMonitorCompileEvents = strings(0,1);
progressActive = false;
progressTask = '';
cancelRequested = false;
cancelEnabled = false;
buildClock = [];
buildTimer = [];
runHierarchy = struct('Models', strings(0,1), 'Blocks', strings(0,1), 'Available', false, 'Diagnostic', '');
runConfirmedCompileCount = NaN;
% The latest Test Manager result is valid only for this open project/run.
reportResult = [];
projectRoot = '';
modelPath = '';
excelPaths = {};
excelCases = struct('Name', {}, 'Rows', {}, 'DurationMs', {}, 'FirstRow', {}, 'LastRow', {});
commonPaths = {};
treeRevision = 0;
runningCases = false;
pendingReport = "";
activeCase = "";
runCatalog = struct('File',{},'Sheet',{},'Name',{});
runVerdicts = strings(0,1);
projectFile = '';
project = emptyProject();
pinSupported = ~verLessThan('matlab','9.10'); % uifigure always-on-top since R2021a.
windowStyle = 'normal';
if pinSupported, windowStyle = 'alwaysontop'; end
app = uifigure('Name', 'Simulink Test Tool', 'WindowStyle', windowStyle, ...
    'Position', [35 40 1180 695], 'Color', paper, ...
    'CloseRequestFcn', @closeApp);
layout = uigridlayout(app, [4 1]);
layout.RowHeight = {48,'1x',60,28};
layout.Padding = [8 6 8 6];
layout.RowSpacing = 5;
layout.BackgroundColor = paper;
headerGrid = uigridlayout(layout,[1 5],'ColumnWidth',{190,'1x',130,75,46}, ...
    'Padding',[8 5 6 5],'BackgroundColor',[1 1 1]);
uilabel(headerGrid,'Text','Simulink Test Tool','FontSize',19,'FontWeight','bold','FontColor',navy);
projectTitle = uilabel(headerGrid,'Text','Open Settings (…) to create or open a project','FontColor',muted);
runTestButton = uibutton(headerGrid, 'Text', 'Run Selected', 'Enable', 'off', ...
    'BackgroundColor', blue, 'FontColor', [1 1 1], 'FontWeight', 'bold', ...
    'ButtonPushedFcn', @runSelectedTests);
runCancelButton = uibutton(headerGrid, 'Text', 'Stop', 'Enable', 'off', ...
    'ButtonPushedFcn', @requestCancel);
menuButton = uibutton(headerGrid,'Text','…','FontSize',20,'Tooltip','Settings and project commands', ...
    'ButtonPushedFcn',@showSettings);
% Each split stores the fraction occupied by the left or bottom pane.
paneShares = [1/3 0.36 0.4];
body = uigridlayout(layout,[3 3],'ColumnWidth',{'1x',7,'2x'},'RowHeight',{'1x',0,0}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',0,'RowSpacing',0);
explorer = uigridlayout(body,[3 1],'RowHeight',{'1x',0,0},'Padding',[0 0 0 0],'RowSpacing',0);
explorer.Layout.Row = 1;
explorer.Layout.Column = 1;
workspaceDivider = makeDivider(body,1,2);
viewerPanel = uipanel(body,'Title','Test Viewer','FontWeight','bold');
viewerPanel.Layout.Row = 1;
viewerPanel.Layout.Column = 3;
heightDivider = makeDivider(body,2,[1 3]);
testLog = uipanel(body,'Title','Execution Log','FontWeight','bold','Visible','off');
testLog.Layout.Row = 3;
testLog.Layout.Column = [1 3];
settings = uifigure('Name','Settings','Visible','off','Position',[95 45 935 655], ...
    'Color',paper,'CloseRequestFcn',@hideSettings);
app.DeleteFcn = @deleteWorkspace;
workspace = uigridlayout(settings,[4 1],'RowHeight',{34,248,'1x',36},'BackgroundColor',paper);
projectGrid = uigridlayout(workspace,[1 5],'ColumnWidth',{'1x',112,112,112,112},'Padding',[0 0 0 0]);
projectLabel = uilabel(projectGrid, 'Text', 'No project open', 'FontColor', muted);
addProjectCommand('New Project', @newProject, 'on');
addProjectCommand('Open Project', @openProject, 'on');
saveProjectItem = addProjectCommand('Save Project', @saveProject, 'off');
closeProjectItem = addProjectCommand('Close Project', @closeProject, 'off');
uipanelFiles = uipanel(workspace, 'Title', 'Model and Test Data', 'FontWeight', 'bold');
fileGrid = uigridlayout(uipanelFiles, [3 4], 'ColumnWidth', {130, '1x', 102, 102}, ...
    'RowHeight', {26, 90, 90}, 'Padding', [12 7 12 7], 'RowSpacing', 5);
uilabel(fileGrid, 'Text', 'Simulink Model');
modelField = uieditfield(fileGrid, 'text', 'Placeholder', '.slx or .mdl file', ...
    'Editable', 'off');
modelButton = uibutton(fileGrid, 'Text', 'Select Model', 'ButtonPushedFcn', @chooseModel);
openModelButton = uibutton(fileGrid, 'Text', 'Open Model', 'Tooltip', 'Open the selected model in Simulink', ...
    'ButtonPushedFcn', @openModel);
[excelList, openTestCaseButton] = workbookControls(2, 'Test Case Excel Files', 'Test Case', false);
[commonList, openCommonButton] = workbookControls(3, 'Test Common Files', 'Test Common', true);

runSettings = uipanel(workspace, 'Title', 'Test Settings', 'FontWeight', 'bold');
runOptions = uigridlayout(runSettings, [6 1], 'RowHeight', {22, 26, 26, 26, 22, 0}, ...
    'Padding', [8 6 8 6], 'RowSpacing', 4, 'Scrollable', 'on');
fastRestart = uicheckbox(runOptions, 'Text', 'Fast Restart mode', ...
    'ValueChangedFcn', @onFastRestartChanged);
simulationOptions = uigridlayout(runOptions, [1 2], 'ColumnWidth', {112, '1x'}, ...
    'Padding', [0 0 0 0], 'ColumnSpacing', 6);
uilabel(simulationOptions, 'Text', 'Simulation Mode');
simulationMode = uidropdown(simulationOptions, 'Items', ...
    {'Normal', 'Accelerator', 'Rapid Accelerator', ...
    'Software-in-the-Loop (SIL)', 'Processor-in-the-Loop (PIL)'}, 'Value', 'Normal');
toleranceOptions = uigridlayout(runOptions,[1 2],'ColumnWidth',{112,'1x'},'Padding',[0 0 0 0]);
uilabel(toleranceOptions,'Text','Absolute tolerance');
toleranceField = uieditfield(toleranceOptions,'numeric','Limits',[0 Inf],'UpperLimitInclusive','off', ...
    'Value',0,'Tooltip','Floating-point equality tolerance, e.g. 0.001 or 0.01');
verifyOptions = uigridlayout(runOptions,[1 2],'ColumnWidth',{112,'1x'},'Padding',[0 0 0 0]);
uilabel(verifyOptions,'Text','Integration verify');
integrationVerify = uidropdown(verifyOptions,'Items',{'Checkpoint only','Whole time group'}, ...
    'Value','Checkpoint only','Tooltip','Verify at the checkpoint or throughout its time group.');
coverageEnabled = uicheckbox(runOptions, 'Text', 'Enable Coverage', ...
    'ValueChangedFcn', @onCoverageChanged);
metricGrid = uigridlayout(runOptions, [5 2], 'RowHeight', {20, 20, 20, 20, 20}, ...
    'Padding', [0 0 0 0], 'RowSpacing', 2, 'ColumnSpacing', 5, 'Visible', 'off');
metricLabels = {'Decision', 'Condition', 'MCDC', 'Lookup table', 'Signal range', ...
    'Signal size', 'Objectives and constraints', 'Integer overflow', 'Relational boundary'};
metricCodes = 'dcmtrzoib';
metricOptions = gobjects(1, numel(metricLabels));
for k = 1:numel(metricLabels)
    metricOptions(k) = uicheckbox(metricGrid, 'Text', metricLabels{k}, 'Value', k == 1);
end

settingsFooter = uigridlayout(workspace,[1 4],'ColumnWidth',{130,'1x',100,105},'Padding',[0 0 0 0]);
pinCheckbox = uicheckbox(settingsFooter, 'Text', 'Always on top', ...
    'Value', pinSupported, 'Enable', matlab.lang.OnOffSwitchState(pinSupported), ...
    'FontColor', navy, 'Tooltip', 'Keep this tool above other windows', ...
    'ValueChangedFcn', @(~, ~) applyWindowPin());
if ~pinSupported
    pinCheckbox.Tooltip = 'Always on top requires MATLAB R2021a or later';
end
uilabel(settingsFooter,'Text','Changes apply immediately. Save writes project settings.','FontColor',muted);
uibutton(settingsFooter,'Text','Close','ButtonPushedFcn',@hideSettings);
saveSettings = uibutton(settingsFooter,'Text','Save','BackgroundColor',blue,'FontColor',[1 1 1], ...
    'ButtonPushedFcn',@saveAndClose);
footer = uigridlayout(layout,[2 1],'RowHeight',{32,23},'Padding',[0 0 0 0],'RowSpacing',4);
actions = uigridlayout(footer,[1 7],'ColumnWidth',{110,135,190,125,100,135,'1x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',6);
openButton = uibutton(actions, 'Text', 'Open Harness', ...
    'Tooltip', 'Open the latest harness, or choose an existing harness file', ...
    'ButtonPushedFcn', @openHarness);
refreshExcelButton = uibutton(actions, 'Text', 'Update Testcases', ...
    'Tooltip', 'Refresh Excel testcases and automatically update compatible scenarios in the Signal Editor MAT', ...
    'ButtonPushedFcn', @reloadExcelPreview);
reloadButton = uibutton(actions, 'Text', 'Load Testcase to Harness', 'Enable', 'off', ...
    'Tooltip', 'Update testcase signals, model ports and Test Assessment in the current harness', ...
    'ButtonPushedFcn', @loadTestcaseToHarness);
buildButton = uibutton(actions, 'Text', 'Build Harness', 'BackgroundColor', blue, ...
    'FontColor', [1 1 1], 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) processHarness(false));
buildTestButton = uibutton(actions, 'Text', 'Build Test', 'Enable', 'off', ...
    'ButtonPushedFcn', @buildTest);
% Hidden until the first completed Run Test in the current project.
genReportButton = uibutton(actions, 'Text', 'Generate Report', 'Visible', 'on', ...
    'Enable', 'off', 'ButtonPushedFcn', @openReportDialog, ...
    'Tooltip', 'Configure and export the latest Test Manager results to project/output');
settingCancelButton = uibutton(actions, 'Text', 'Cancel', 'Enable', 'off', ...
    'ButtonPushedFcn', @requestCancel);
statusBar = uigridlayout(footer,[1 3],'ColumnWidth',{'1x',122,165},'Padding',[0 0 0 0]);
statusLabel = uilabel(statusBar,'Text','Ready','FontColor',muted);
explorerToggle = uibutton(statusBar,'Text','Hide Explorer','ButtonPushedFcn',@toggleExplorer);
logToggle = uibutton(statusBar,'Text','Show Execution Log','ButtonPushedFcn',@toggleLog);
testcases = uipanel(explorer,'Title','Test Explorer','FontWeight','bold');
testcaseGrid = uigridlayout(testcases, [2 1], 'RowHeight', {28, '1x'}, ...
    'Padding', [10 6 10 10], 'RowSpacing', 5);
testcaseToolbar = uigridlayout(testcaseGrid, [1 2], ...
    'ColumnWidth', {'1x', 100}, 'Padding', [0 0 0 0], 'ColumnSpacing', 6);
testcaseCount = uilabel(testcaseToolbar, 'Text', 'Select an Excel file to import test cases.', ...
    'FontColor', muted);
testcaseSelectAll = uibutton(testcaseToolbar, 'Text', 'Select All', 'Enable', 'off', ...
    'ButtonPushedFcn', @(~, ~) toggleAllCases());
% Keep logical checkbox data for Run Test and scenario mapping.
% The HTML tree renders the same ordered rows used by Test Manager.
testcaseList = uitable(app, 'Data', emptyTestcaseTable(), ...
    'ColumnName', {'Select', 'Test Case'}, 'ColumnEditable', [true false], ...
    'ColumnWidth', {54, 'auto'}, 'RowName', {}, 'Visible', 'off');
testcaseRows = uihtml(testcaseGrid,'HTMLSource', ...
    fullfile(fileparts(mfilename('fullpath')),'runCaseTree.html'), ...
    'DataChangedFcn',@handleTreeAction);
testcaseRows.Layout.Row = 2;
signalDivider = makeDivider(explorer,2,1);
signalsPanel = uipanel(explorer,'Title','Signals','FontWeight','bold');
signalsPanel.Layout.Row = 3;
signalsPanel.Visible = 'off';
testLogLayout = uigridlayout(testLog,[3 1],'RowHeight',{30,24,'1x'}, ...
    'Padding',[10 6 10 10],'RowSpacing',4);
runMonitorBar = uigridlayout(testLogLayout,[1 4], ...
    'ColumnWidth',{175,'1x',170,'1.3x'},'Padding',[0 0 0 0], ...
    'ColumnSpacing',6);
buildElapsedLabel = uilabel(runMonitorBar,'Text','Build elapsed: 00:00:00', ...
    'FontWeight','bold','FontColor',navy);
runStatusLabel = uilabel(runMonitorBar,'Text','Run status: Ready', ...
    'FontWeight','bold','FontColor',muted);
runElapsedLabel = uilabel(runMonitorBar,'Text','Run elapsed: 00:00:00', ...
    'FontWeight','bold','FontColor',navy);
runCompileLabel = uilabel(runMonitorBar,'Text','Compile: not measured', ...
    'FontColor',muted);
runActiveLabel = uilabel(testLogLayout,'Text','Testcase Running: —', ...
    'FontWeight','bold','FontColor',blue);
runActiveLabel.Layout.Row = 2;
% Keep operation-specific diagnostics for TXT exports and progress row indices.
buildMessages = strings(0,1);
testMessages = strings(0,1);
richRunLog = uihtml(testLogLayout,'HTMLSource','<div></div>');
richRunLog.Layout.Row = 3;
dividers = [workspaceDivider,heightDivider,signalDivider];
app.WindowButtonDownFcn = @beginPaneDrag;
paneDrag = [];
dataViewer = testDataViewer(viewerPanel,@appendTestLog,signalsPanel);
progressPanel = uipanel(layout,'BorderType','none','BackgroundColor',paper);
progressPanel.Layout.Row = 4;
progressLayout = uigridlayout(progressPanel,[1 3], ...
    'ColumnWidth',{215,'1x',54},'RowHeight',{'1x'}, ...
    'Padding',[4 4 4 4],'ColumnSpacing',10,'BackgroundColor',paper);
progressText = uilabel(progressLayout,'Text','Ready', ...
    'FontColor',muted,'FontSize',11,'Tooltip','Current app task and stage');
progressBar = uigauge(progressLayout,'linear', ...
    'Limits',[0 100],'Value',0,'MajorTicks',[], 'MinorTicks',[]);
progressBar.Tooltip = 'Completed workflow milestones, not simulation time';
progressPercent = uilabel(progressLayout,'Text','0%', ...
    'HorizontalAlignment','right','FontColor',muted);

updateProjectView();
renderRunLog();
setBusy(false);
clearSignalView();
restartTimer = timer('ExecutionMode','fixedSpacing','Period',0.5,'BusyMode','drop', ...
    'TimerFcn',@(~,~) observeFastRestart(false));
start(restartTimer);

    function deleteWorkspace(~,~)
        if ~isempty(restartTimer) && isvalid(restartTimer)
            stop(restartTimer);
            delete(restartTimer);
        end
        if isvalid(settings), delete(settings); end
    end

    function showSettings(~,~)
        if busy, return; end
        observeFastRestart(false);
        if pinSupported, app.WindowStyle = 'normal'; end
        settings.Visible = 'on';
        figure(settings);
    end

    function hideSettings(~,~)
        settings.Visible = 'off';
        applyWindowPin();
        figure(app);
    end

    function saveAndClose(~,~)
        if ~busy && ~isempty(projectRoot) && saveSelection(true)
            statusLabel.Text = 'Project saved';
            hideSettings([],[]);
        end
    end

    function bar = makeDivider(parent,row,col)
        bar = uipanel(parent,'BorderType','none','BackgroundColor',[0.76 0.80 0.85]);
        bar.Layout.Row = row;
        bar.Layout.Column = col;
    end

    function clearSignalView()
        activeCase = "";
        dataViewer.clear();
        arrangePanes();
    end

    function sizes = paneSizes(index,shown)
        leftRight = index == 1;
        if ~shown
            sizes = {'1x',0,0};
            if leftRight, sizes = fliplr(sizes); end
            return
        end
        weight = round(10000 * paneShares(index));
        sizes = {sprintf('%dx',weight),7,sprintf('%dx',10000-weight)};
        if ~leftRight, sizes = fliplr(sizes); end
    end

    function arrangePanes()
        withExplorer = strcmp(explorer.Visible,'on');
        withLogs = strcmp(testLog.Visible,'on');
        withSignals = activeCase ~= "";
        body.ColumnWidth = paneSizes(1,withExplorer);
        body.RowHeight = paneSizes(2,withLogs);
        explorer.RowHeight = paneSizes(3,withSignals);
        signalsPanel.Visible = withSignals;
        dividers(1).Visible = withExplorer;
        dividers(2).Visible = withLogs;
        dividers(3).Visible = withExplorer && withSignals;
    end

    function beginPaneDrag(~,~)
        if ~isempty(paneDrag) || ~strcmp(app.SelectionType,'normal'), return; end
        pt = app.CurrentPoint;
        for k = 1:numel(dividers)
            if strcmp(dividers(k).Visible,'off'), continue; end
            rect = getpixelposition(dividers(k),true);
            offset = pt - rect(1:2);
            if any(offset < 0) || any(offset > rect(3:4)), continue; end
            % Figure coordinates increase rightwards and upwards.
            dim = 1 + (k > 1);
            first = {testcases,testLog,signalsPanel};
            second = {viewerPanel,viewerPanel,testcases};
            extent = first{k}.Position(dim+2);
            total = extent + second{k}.Position(dim+2);
            if total <= 0, return; end
            paneDrag = struct('index',k,'dim',dim,'start',pt(dim),'extent',extent,'total',total);
            paneDrag.motion = app.WindowButtonMotionFcn;
            paneDrag.up = app.WindowButtonUpFcn;
            paneDrag.pointer = app.Pointer;
            app.WindowButtonUpFcn = @endPaneDrag;
            app.WindowButtonMotionFcn = @movePaneDrag;
            app.Pointer = 'fleur';
            dividers(k).BackgroundColor = blue;
            return
        end
    end

    function movePaneDrag(~,~)
        if isempty(paneDrag), return; end
        d = paneDrag;
        minimum = [210 340; 115 220; 110 100];
        limits = min(minimum(d.index,:),0.45*d.total);
        pixels = d.extent + app.CurrentPoint(d.dim) - d.start;
        paneShares(d.index) = max(limits(1),min(d.total-limits(2),pixels)) / d.total;
        switch d.index
            case 1, body.ColumnWidth = paneSizes(1,true);
            case 2, body.RowHeight = paneSizes(2,true);
            case 3, explorer.RowHeight = paneSizes(3,true);
        end
    end

    function endPaneDrag(~,~)
        if isempty(paneDrag), return; end
        app.WindowButtonMotionFcn = paneDrag.motion;
        app.WindowButtonUpFcn = paneDrag.up;
        app.Pointer = paneDrag.pointer;
        dividers(paneDrag.index).BackgroundColor = [0.76 0.80 0.85];
        paneDrag = [];
    end

    function toggleExplorer(~,~)
        if strcmp(explorer.Visible,'on')
            explorer.Visible = 'off';
            explorerToggle.Text = 'Show Explorer';
        else
            explorer.Visible = 'on';
            explorerToggle.Text = 'Hide Explorer';
        end
        arrangePanes();
    end

    function toggleLog(~,~)
        if strcmp(testLog.Visible,'on')
            testLog.Visible = 'off';
            logToggle.Text = 'Show Execution Log';
        else
            testLog.Visible = 'on';
            logToggle.Text = 'Hide Execution Log';
        end
        arrangePanes();
    end

    function updateProjectView()
        if isempty(projectRoot)
            projectTitle.Text = 'Open Settings (…) to create or open a project';
        else
            projectTitle.Text = strjoin({projectLabel.Text,fileLabel(modelPath)},' / ');
        end
    end

    function button = addProjectCommand(label, action, enabled)
        button = uibutton(projectGrid, 'Text', label, 'Enable', enabled, ...
            'BackgroundColor', paper, 'FontColor', navy, ...
            'ButtonPushedFcn', @(source, event) runProjectCommand(source, event, action));
    end

    function runProjectCommand(source, event, action)
        if busy, return; end
        action(source, event);
    end

    function applyWindowPin()
        if ~pinSupported || ~isvalid(app), return; end
        if pinCheckbox.Value && strcmp(settings.Visible,'off')
            app.WindowStyle = 'alwaysontop';
        else
            app.WindowStyle = 'normal';
        end
    end

    function restorePin = suspendWindowPin()
        % Native and separate modal dialogs need to appear above the app.
        if strcmp(app.WindowStyle,'alwaysontop')
            app.WindowStyle = 'normal';
        end
        restorePin = onCleanup(@applyWindowPin);
    end

    function [file, folder] = showFileDialog(dialogFunction, varargin)
        restorePin = suspendWindowPin(); %#ok<NASGU>
        [file, folder] = dialogFunction(varargin{:});
    end

    function newProject(~, ~)
        [name, root] = showFileDialog(@uiputfile, {'*.prj', 'Simulink Testing project (*.prj)'}, ...
            'New Project', fullfile(pwd, 'project.prj'));
        if isequal(name, 0)
            return
        end
        [~, stem, extension] = fileparts(name);
        if isempty(extension)
            name = [name '.prj'];
            extension = '.prj';
        end
        if isempty(stem) || any(strcmp(stem, {'.','..'})) || ~strcmpi(extension, '.prj')
            uialert(settings, 'Enter a project filename ending in .prj.', 'New Project');
            return
        end
        root = fullfile(root, stem);
        file = fullfile(root, name);
        try
            if isfolder(root) || isfile(root)
                error('BusHarnessApp:ProjectExists', ...
                    'The project folder already exists. Choose another project name or location.');
            end
            if ~saveSelection()
                return
            end
            makeFolder(fullfile(root, 'input'));
            makeFolder(fullfile(root, 'output'));
            data = emptyProject();
            writeProject(file, data);
            showProject(root, data, file);

        catch failure
            appendLog(buildFailureLines(failure, 'Could Not Create Project'));
            uialert(app, failure.message, 'Could Not Create Project');
        end
    end

    function openProject(~, ~)
        [name, root] = showFileDialog(@uigetfile, {'*.prj;project.json', 'Simulink Testing projects (*.prj, project.json)'}, ...
            'Open Project', pwd);
        if isequal(name, 0)
            return
        end
        loadProject(root, name);
    end

    function loadProject(root, name)
        try
            if ~saveSelection()
                return
            end
            if strcmpi(name, 'project.json')
                existingProjects = projectFiles(root);
                if numel(existingProjects) > 1
                    error('BusHarnessApp:ProjectSelection', ...
                        'This folder contains multiple .prj files. Select one using Open Project.');
                end
                name = 'project.json';
                if ~isempty(existingProjects)
                    name = existingProjects(1).name;
                end
            end
            [~, ~, extension] = fileparts(name);
            if ~strcmpi(extension, '.prj') && ~strcmpi(name, 'project.json')
                error('BusHarnessApp:ProjectFormat', 'Select a .prj file or project.json.');
            end
            file = fullfile(root, name);
            data = readProject(file);
            if strcmpi(name, 'project.json')
                file = fullfile(root, 'project.prj');
                writeProject(file, data);
            end
            makeFolder(fullfile(root, 'input'));
            makeFolder(fullfile(root, 'output'));
            showProject(root, data, file);
        catch failure
            appendLog(buildFailureLines(failure, 'Could Not Open Project'));
            uialert(settings, failure.message, 'Could Not Open Project');
        end
    end

    function closeProject(~, ~)
        if busy || isempty(projectRoot)
            return
        end
        choice = uiconfirm(settings, 'Save the current project before closing?', 'Close Project', ...
            'Options', {'Save', 'Don''t Save', 'Cancel'}, 'DefaultOption', 1, 'CancelOption', 3);
        switch choice
            case 'Save'
                if ~saveSelection(true)
                    return
                end
            case 'Don''t Save'
                % Close without writing the project file again.
            otherwise
                return
        end
        showProject('', emptyProject(), '');
    end

    function showProject(root, data, file)
        restartFile = '';
        restartError = '';
        projectRoot = root;
        projectFile = file;
        project = data;
        clearSignalView();
        lastInfo = [];
        reportResult = [];
        runCatalog = runCatalog([]);
        runVerdicts = strings(0,1);
        testcaseList.Data = emptyTestcaseTable();
        renderRunTestcaseRows();
        stopRunMonitor();
        runStatusLabel.Text = 'Run status: Ready';
        buildElapsedLabel.Text = 'Build elapsed: 00:00:00';
        runElapsedLabel.Text = 'Run elapsed: 00:00:00';
        runCompileLabel.Text = 'Compile: not measured';
        runMonitorStarted = [];
        runMonitorHarness = '';
        buildMessages = strings(0,1);
        testMessages = strings(0,1);
        runActiveLabel.Text = 'Testcase Running: —';
        renderRunLog();
        options = struct('FastRestart',false,'Mode','Normal','Coverage',false, ...
            'Tolerance',0,'Verify','Checkpoint only','Metrics','d');
        if isfield(data,'TestSettings')
            saved = data.TestSettings;
            if isstruct(saved) && isscalar(saved) && isfield(saved,'Verify') && isequal(saved.Verify,'Off')
                saved.Verify = 'Checkpoint only';
            end
            if isstruct(saved) && isscalar(saved) && all(isfield(saved,fieldnames(options))) && ...
                    islogical(saved.FastRestart) && isscalar(saved.FastRestart) && ...
                    islogical(saved.Coverage) && isscalar(saved.Coverage) && ...
                    ischar(saved.Mode) && any(strcmp(saved.Mode,simulationMode.Items)) && ...
                    ischar(saved.Verify) && any(strcmp(saved.Verify,integrationVerify.Items)) && ...
                    isnumeric(saved.Tolerance) && isscalar(saved.Tolerance) && ...
                    isfinite(saved.Tolerance) && saved.Tolerance >= 0 && ischar(saved.Metrics)
                options = saved;
            end
        end
        fastRestart.Value = options.FastRestart;
        simulationMode.Value = options.Mode;
        coverageEnabled.Value = options.Coverage;
        toleranceField.Value = options.Tolerance;
        integrationVerify.Value = options.Verify;
        for k = 1:numel(metricOptions)
            metricOptions(k).Value = contains(options.Metrics,metricCodes(k));
        end
        updateCoverageVisibility();
        modelPath = data.ModelFile;
        modelField.Value = fileLabel(modelPath);
        setExcelFiles(cellfun(@(path) testcasePath(root, path), ...
            data.TestCaseFiles, 'UniformOutput', false), false);
        setExcelFiles(data.CommonFiles, true);
        statusLabel.Text = 'Ready';
        projectLabel.Text = 'No project open';
        if ~isempty(root)
            [~, projectName] = fileparts(projectFile);
            projectLabel.Text = ['Project: ' projectName];

        end
        updateProjectView();
        setBusy(false);
        readTestcaseNames();
    end

    function saveProject(~, ~)
        if ~busy && ~isempty(projectRoot) && saveSelection(true)
            statusLabel.Text = 'Project saved';
            uialert(settings,'Project saved.','Settings','Icon','info');
        end
    end

    function [ok, saveFailure] = saveSelection(forceWrite)
        if nargin == 0
            forceWrite = false;
        end
        ok = true;
        saveFailure = [];
        if isempty(projectRoot)
            return
        end
        observeFastRestart(false);
        data = project;
        try
            data.TestSettings = struct('FastRestart',logical(fastRestart.Value),'Mode',simulationMode.Value, ...
                'Coverage',logical(coverageEnabled.Value),'Tolerance',toleranceField.Value, ...
                'Verify',integrationVerify.Value,'Metrics',metricCodes(logical([metricOptions.Value])));
            data.ModelFile = modelPath;
            updateProjectView();
            data.TestCaseFiles = excelPaths;
            data.CommonFiles = commonPaths;
            if forceWrite || ~isequal(data, project) || ~isfile(projectFile)
                writeProject(projectFile, data);
                project = data;
            end
        catch failure
            ok = false;
            saveFailure = failure;
            appendLog(buildFailureLines(failure, ['Could Not Save Project: ' projectFile]));
            uialert(app, sprintf('%s\n\nProject file: %s', failure.message, projectFile), ...
                'Could Not Save Project');
        end
    end

    function folder = harnessPickerFolder()
        folder = pwd;
        if ~isempty(projectRoot)
            folder = fullfile(projectRoot, 'input');
        end
    end

    function chooseModel(~, ~)
        [name, folder] = showFileDialog(@uigetfile, {'*.slx;*.mdl', 'Model Simulink (*.slx, *.mdl)'}, ...
            'Select Model', pwd);
        if ~isequal(name, 0)
            modelPath = fullfile(folder, name);
            modelField.Value = name;
            saveSelection();
        end
    end

    function [list, openFile] = workbookControls(row, label, actionLabel, isCommon)
        heading = uilabel(fileGrid, 'Text', label);
        heading.Layout.Row = row;
        heading.Layout.Column = 1;
        list = uilistbox(fileGrid, 'Items', {}, 'Multiselect', 'on');
        list.Layout.Row = row;
        list.Layout.Column = 2;
        controls = uigridlayout(fileGrid, [2 2], 'RowHeight', {35, 32}, ...
            'Padding', [0 0 0 0], 'RowSpacing', 5);
        controls.Layout.Row = row;
        controls.Layout.Column = [3 4];
        uiimage(controls, 'ImageSource', fullfile(iconFolder,'add.svg'), 'ScaleMethod','fit', ...
            'Tooltip', ['Add ' label], 'ImageClickedFcn', @(~, ~) chooseExcel(label, isCommon));
        uiimage(controls, 'ImageSource', fullfile(iconFolder,'remove.svg'), 'ScaleMethod','fit', ...
            'Tooltip', 'Remove selected files', 'ImageClickedFcn', @(~, ~) removeExcel(isCommon));
        openFile = uibutton(controls, 'Text', ['Open ' actionLabel], ...
            'ButtonPushedFcn', @(~, ~) openWorkbook(isCommon));
        openFile.Layout.Row = 2;
        openFile.Layout.Column = [1 2];
    end

    function [list, paths] = workbookList(isCommon)
        if isCommon
            list = commonList;
            paths = commonPaths;
        else
            list = excelList;
            paths = excelPaths;
        end
    end

    function chooseExcel(label, isCommon)
        if isempty(projectRoot) || busy, return; end
        [names, folder] = showFileDialog(@uigetfile, {'*.xlsx;*.xls;*.xlsm', 'Excel files'}, ...
            ['Select ' label], pwd, 'MultiSelect', 'on');
        if isequal(names, 0)
            return
        end
        [~, paths] = workbookList(isCommon);
        added = cellstr(fullfile(string(folder), string(names)));
        updateExcelFiles(unique([paths(:); added(:)], 'stable'), isCommon);
    end

    function removeExcel(isCommon)
        if busy
            return
        end
        [list, paths] = workbookList(isCommon);
        selected = list.Value;
        if ~isempty(selected)
            paths(selected) = [];
            updateExcelFiles(paths, isCommon);
        end
    end

    function updateExcelFiles(files, isCommon)
        [list, previous] = workbookList(isCommon);
        selection = list.Value;
        setExcelFiles(files, isCommon);
        if ~saveSelection()
            setExcelFiles(previous, isCommon);
            list.Value = selection;
        end
        readTestcaseNames();
    end

    function setExcelFiles(files, isCommon)
        [list, ~] = workbookList(isCommon);
        files = reshape(files, 1, []);
        if isCommon
            commonPaths = files;
        else
            excelPaths = files;
        end
        list.Value = {};
        list.ItemsData = [];
        list.Items = cellfun(@fileLabel, files, 'UniformOutput', false);
        list.ItemsData = 1:numel(files);
        list.Value = {};
    end

    function openModel(~, ~)
        try
            file = modelPath;
            requireFile(file, [".slx", ".mdl"], 'model');
            open_system(char(file));
        catch failure
            appendLog(buildFailureLines(failure, 'Could Not Open Model'));
            uialert(app, failure.message, 'Could Not Open Model');
        end
    end

    function openWorkbook(isCommon)
        try
            [list, paths] = workbookList(isCommon);
            selected = list.Value;
            if numel(selected) ~= 1
                error('BusHarnessApp:ExcelSelection', 'Select one Excel file in the list to open.');
            end
            file = paths{selected(1)};
            requireFile(file, [".xlsx", ".xls", ".xlsm"], 'Excel');
            if ispc
                winopen(char(file));
            else
                open(char(file));
            end
        catch failure
            appendLog(buildFailureLines(failure, 'Could Not Open Excel File'));
            uialert(app, failure.message, 'Could Not Open Excel File');
        end
    end

    function imported = importedScenarioNames()
        imported = strings(0,1);
        if isempty(projectRoot) || isempty(project.ScenarioFile)
            return
        end
        file = fullfile(projectRoot, project.ScenarioFile);
        if ~isfile(file)
            return
        end
        try
            variables = whos('-file', file);
            imported = reshape(string({variables(strcmp({variables.class}, ...
                'Simulink.SimulationData.Dataset')).name}), [], 1);
        catch failure
            appendLog(buildFailureLines(failure, 'Could Not Read Signal Editor Scenarios'));
        end
    end

    function [caseCount, previewFailure] = readTestcaseNames()
        caseCount = 0;
        previewFailure = [];
        dataViewer.setExcelInputs(excelPaths,commonPaths);
        previousRun = testcaseList.Data;
        selectedRun = previousRun.TestCase(previousRun.Selected);
        if isempty(excelPaths)
            clearSignalView();
            testcaseList.Data = emptyTestcaseTable();
            renderRunTestcaseRows();
            testcaseCount.Text = 'Select an Excel file to import test cases.';
            refreshSelectAllButtons();
            return
        end
        try
            [names, entries] = readHarnessExcelNames(excelPaths);
            caseCount = numel(names);
            imported = importedScenarioNames();
            alreadyLoaded = ismember(harnessScenarioNames(names), imported);
            current = unique(names(alreadyLoaded),'stable');
            [~,positions] = ismember(current,names);
            newCatalog = entries(positions);
            verdicts = strings(numel(current),1);
            [known,old] = ismember(current,previousRun.TestCase);
            for n = reshape(find(known),1,[])
                if runCatalog(old(n)).File == newCatalog(n).File && runCatalog(old(n)).Sheet == newCatalog(n).Sheet
                    verdicts(n) = runVerdicts(old(n));
                end
            end
            if activeCase ~= "" && ~any(current == activeCase)
                clearSignalView();
            end
            runCatalog = newCatalog;
            runVerdicts = verdicts;
            testcaseList.Data = table(ismember(current, selectedRun), current, ...
                'VariableNames', {'Selected', 'TestCase'});
            renderRunTestcaseRows();
            testcaseCount.Text = sprintf('%d imported test case(s)', numel(current));
            duplicateNames = unique(names(arrayfun(@(j) nnz(strcmpi(names,names(j)))>1, 1:numel(names))));
            if ~isempty(duplicateNames)
                testcaseCount.Text = 'Duplicate testcase names. See Execution Log.';
                appendLog("Duplicate testcase names: " + strjoin(duplicateNames,', '));
            end
            refreshSelectAllButtons();
        catch failure
            previewFailure = failure;
            appendLog(buildFailureLines(failure, 'Excel preview failed'));
            testcaseList.Data = emptyTestcaseTable();
            renderRunTestcaseRows();
            testcaseCount.Text = 'Could not preview Excel test cases.';
            refreshSelectAllButtons();
        end

    end

    function reloadExcelPreview(~, ~)
        % A lightweight Excel refresh automatically updates existing MAT
        % scenarios. Do not change the harness or create new scenarios here.
        if busy, return; end
        setBusy(true);
        cleanup = onCleanup(@() setBusy(false)); %#ok<NASGU>
        beginProgress('Reload Testcase','Reading latest Excel data');
        try
            checkCancel();
            if isempty(excelPaths)
                error('BusHarnessApp:ExcelSelection', ...
                    'Add at least one testcase Excel file before reloading.');
            end
            [count, previewFailure] = readTestcaseNames();
            stepProgress(10,'Excel testcase list refreshed');
            checkCancel();
            if ~isempty(previewFailure)
                rethrow(previewFailure);
            end
            harnessFile = string(savedHarnessFile());
            if harnessFile == "" || ~isfile(harnessFile)
                setBuildMessages({'Reload Testcase Successful'; ...
                    sprintf('Excel testcase(s) displayed: %d',count); ...
                    'No harness exists yet: MAT unchanged. Use Build Harness first.'});
                statusLabel.Text = 'Excel testcase list refreshed';
                finishProgress(true,'Excel preview updated; no harness MAT yet');
                return
            end
            % Auto-update all existing scenarios irrespective of checkbox
            % state. Checkbox selections are for full harness operations.
            processHarness(true, true);
        catch failure
            if strcmp(failure.identifier,'BusHarnessApp:Cancelled')
                finishProgress(false,'Cancelled');
                setBuildMessages({'Reload Testcase Cancelled'});
                statusLabel.Text = 'Reload Testcase cancelled';
                return
            end
            failedStage = string(progressText.Text);
            finishProgress(false,'Reload Testcase failed');
            setBuildMessages({'Reload Testcase Failed'});
            appendLog(failedStage);
            appendLog(buildFailureLines(failure, 'Error'));
            statusLabel.Text = 'Reload Testcase failed';
            saveHarnessErrorLog("Reload Testcase",strings(0,1));
        end
    end

    function loadTestcaseToHarness(~, ~)
        % Structural updates operate on the saved harness and all Excel cases.
        if busy, return; end
        choice = uiconfirm(app, ...
            ['Update Signal Editor and Test Assessment from all Excel testcases? ' ...
             'Save your harness edits first. ' ...
             'Use Build Test afterward if the testcase list changes.'], ...
            'Update Existing Harness', ...
            'Options',{'Update','Cancel'},'DefaultOption','Cancel', ...
            'CancelOption','Cancel');
        if strcmp(choice,'Update')
            processHarness(false, true);
        end
    end

    function toggleAllCases()
        rows = testcaseList.Data;
        if busy || isempty(rows), return; end
        rows.Selected(:) = ~all(rows.Selected);
        testcaseList.Data = rows;
        renderRunTestcaseRows();
        refreshSelectAllButtons();
    end

    function renderRunTestcaseRows()
        if ~isvalid(testcaseRows), return; end
        rows = testcaseList.Data;
        treeRevision = treeRevision + 1;
        items = cell(1,height(rows));
        for idx = 1:height(rows)
            entry = runCatalog(idx);
            items{idx} = struct('index',idx,'name',char(entry.Name), ...
                'file',char(entry.File),'sheet',char(entry.Sheet), ...
                'checked',logical(rows.Selected(idx)),'status',char(runVerdicts(idx)));
        end
        payload = struct('revision',treeRevision,'active',char(activeCase),'project',char(projectFile), ...
            'busy',logical(busy),'running',logical(runningCases),'canRun',strcmp(char(runTestButton.Enable),'on'),'rows',{items});
        testcaseRows.Data = jsonencode(payload);
    end

    function handleTreeAction(src,~)
        try
            request = jsondecode(src.Data);
            if ~isfield(request,'action') || request.revision ~= treeRevision, return; end
            rows = testcaseList.Data;
            idx = find(rows.TestCase == string(request.name));
            if numel(idx) ~= 1, return; end
            inspect = any(string(request.action) == ["view","report"]);
            if busy && ~(runningCases && inspect), return; end
            if ~inspect
                rows.Selected = ismember((1:height(rows))',request.checked(:));
                testcaseList.Data = rows;
                refreshSelectAllButtons();
                sameBook = reshape(string({runCatalog.File}),[],1) == runCatalog(idx).File;
                sameSheet = sameBook & reshape(string({runCatalog.Sheet}),[],1) == runCatalog(idx).Sheet;
            end
            switch string(request.action)
                case "view"
                    scenarios = harnessScenarioNames(rows.TestCase);
                    file = fullfile(projectRoot,project.ScenarioFile);
                    activeCase = rows.TestCase(idx);
                    arrangePanes();
                    dataViewer.select(scenarios(idx),activeCase,file);
                case "report"
                    if runningCases
                        pendingReport = rows.TestCase(idx);
                        statusLabel.Text = char("Report after run: " + pendingReport);
                        return
                    end
                    scenarios = harnessScenarioNames(rows.TestCase);
                    dataViewer.report(scenarios(idx),rows.TestCase(idx));
                case "runSheet"
                    if strcmp(char(runTestButton.Enable),'on')
                        runCases(rows.TestCase(sameSheet));
                    end
                case "updateSheet"
                    updateScenarios(find(sameSheet));
                case "updateBook"
                    updateScenarios(find(sameBook));
                case "run"
                    if strcmp(char(runTestButton.Enable),'on')
                        runCases(rows.TestCase(idx));
                    end
                case "update"
                    updateScenarios(idx);
                case "open"
                    openHarnessForTestcase(rows.TestCase(idx));
            end
        catch failure
            lines = buildFailureLines(failure,'Run Test tree');
            appendTestLog(lines);
            saveOperationErrorLog("Run Test tree",lines,@appendTestLog, ...
                "Project: " + string(projectFile),strings(0,1));
            renderRunTestcaseRows();
        end
    end

    function updateScenarios(idx)
        entry = runCatalog(idx(1));
        idx = idx(:);
        names = testcaseList.Data.TestCase;
        scenarios = harnessScenarioNames(names);
        beginProgress('Update testcase','Reading Excel');
        setBusy(true);
        cleanup = onCleanup(@() setBusy(false)); %#ok<NASGU>
        sheets = reshape(string({runCatalog(idx).Sheet}),[],1);
        context = ["Workbook: " + entry.File; "Sheets: " + strjoin(unique(sheets),", "); ...
            "Testcase: " + names(idx); "Scenario: " + scenarios(idx)];
        diagnostics = strings(0,1);
        appendTestLog("Updating " + string(numel(idx)) + " testcase(s) from " + entry.File);
        try
            checkCancel();
            requireHarnessFunction('createBusTestHarness',8);
            % Validate the entire scope before writing the scenario MAT once.
            prepared = cell(numel(idx),1);
            for sheet = reshape(unique(sheets,'stable'),1,[])
                sourceCases = readHarnessExcel(entry.File,commonPaths, ...
                    entry.File + newline + sheet,@checkCancel);
                for pos = reshape(find(sheets == sheet),1,[])
                    checkCancel();
                    match = find(string({sourceCases.Name}) == names(idx(pos)));
                    if numel(match) ~= 1
                        error('BusHarnessApp:MissingCase','Testcase "%s" was moved or renamed. Reload the Excel list.',char(names(idx(pos))));
                    end
                    one = sourceCases(match);
                    one.Name = scenarios(idx(pos));
                    prepared{pos} = one;
                end
            end
            updates = vertcat(prepared{:});
            stepProgress(50,'Updating Signal Editor scenarios');
            harnessPath = savedHarnessFile();
            requireFile(harnessPath,[".slx",".mdl"],'harness');
            if isempty(modelPath)
                error('BusHarnessApp:MissingModel','Select the project model before updating a testcase.');
            end
            [~,failure,diagnostics] = captureCommandDiagnostics(@() ...
                createBusTestHarness(string(modelPath),"",entry.File,string(fileparts(harnessPath)), ...
                "",string(harnessPath),@checkCancel,updates));
            if ~isempty(diagnostics), appendTestLog(diagnostics); end
            if ~isempty(failure), rethrow(failure); end
            setCancellable(false);
            runVerdicts(idx) = "";
            reportResult = [];
            updateReportButton();
            clearSignalView();
            dataViewer.setExcelInputs(excelPaths,commonPaths);
            appendTestLog("Updated MAT scenarios: " + strjoin(scenarios(idx),", ") + ...
                ". Other scenarios unchanged. Signal Editor runtime cache not verified.");
            finishProgress(true,'Testcase updated');
        catch failure
            finishProgress(false,'Testcase update stopped');
            lines = buildFailureLines(failure,"Update testcases in " + entry.File);
            appendTestLog(lines);
            saveOperationErrorLog("Update testcase",[string(lines(:));string(diagnostics(:))], ...
                @appendTestLog,context,names(idx));
        end
    end

    function refreshSelectAllButtons()
        updateSelectAllButton(testcaseSelectAll, testcaseList.Data);
    end

    function updateSelectAllButton(btn, rows)
        if isempty(rows) || height(rows) == 0
            btn.Text = 'Select All';
            btn.Enable = 'off';
        else
            if all(rows.Selected)
                btn.Text = 'Deselect All';
            else
                btn.Text = 'Select All';
            end
            btn.Enable = matlab.lang.OnOffSwitchState(~busy);
        end
    end

    function appendLog(lines)
        lines = regexprep(string(lines),'(?i)<a\s+[^>]*>(.*?)</a>','$1');
        setBuildMessages([buildMessages; lines(:)]);
    end

    function setBuildMessages(messages)
        buildMessages = string(messages(:));
        renderRunLog(true);
    end

    function processHarness(reload, updateAll)
        if nargin < 2
            updateAll = false;
        end
        fromPreview = reload && updateAll;
        if busy && ~fromPreview
            return
        end
        % Reset harness messages for each button press; no paths/version/debug text.
        if reload
            operation = "Reload Testcase";
        elseif updateAll
            operation = "Load Testcase to Harness";
        else
            operation = "Build Harness";
        end
        setBuildMessages({char(operation + " in progress...")});
        if ~fromPreview
            setBusy(true);
            cleanup = onCleanup(@() setBusy(false)); %#ok<NASGU>
        end
        beginProgress(operation,'Validating project and testcase selection');
        mergedFile = '';
        mergedBackup = '';
        operationCommitted = false;
        selected = strings(0,1);
        total = 0;
        commandDiagnostics = strings(0,1);
        stopDiagnosticCapture = startDiagnosticCapture();
        diagnosticCleanup = onCleanup(stopDiagnosticCapture); %#ok<NASGU>
        try
            if ~reload
                buildClock = tic;
                clockCleanup = onCleanup(@stopBuildClock); %#ok<NASGU>
                updateBuildClock();
                buildTimer = timer('ExecutionMode','fixedSpacing','Period',1, ...
                    'TimerFcn',@(~,~) updateBuildClock());
                start(buildTimer);
            end
            checkCancel();
            model = string(modelPath);
            excel = string(excelPaths);
            if isempty(excel)
                error('BusHarnessApp:ExcelSelection', 'Add at least one testcase Excel file.');
            end
            for f = [reshape(excel,1,[]), reshape(string(commonPaths),1,[])]
                requireFile(f, [".xlsx", ".xls", ".xlsm"], 'Excel');
            end
            requireHarnessFunction('readHarnessExcel',4);
            stepProgress(15,'Reading and validating Excel workbooks');
            [allCases, merged] = readHarnessExcel(excel, commonPaths, strings(0,1), @checkCancel);
            % Build and structural load use the complete validated workbook set.
            % Run Selected checkboxes never limit the generated harness.
            excelNames = reshape(string({allCases.Name}),[],1);
            selected = excelNames;
            if reload
                currentMatNames = importedScenarioNames();
                availableNames = harnessScenarioNames(excelNames);
                selected = excelNames(ismember(availableNames,currentMatNames));
            end
            total = numel(selected);
            if total == 0
                error('BusHarnessApp:ImportSelection', 'No compatible existing testcase is available for this operation. Build Harness or use Load Testcase to Harness.');
            end
            requireFile(model, [".slx", ".mdl"], 'model');
            requireHarnessFunction('createBusTestHarness',7 + 2*~reload + (~reload && updateAll));
            [saved, saveFailure] = saveSelection();
            if ~saved
                rethrow(saveFailure);
            end
            outputFolder = pwd;
            if ~isempty(projectRoot)
                outputFolder = fullfile(projectRoot, 'input');
                if ~isfolder(outputFolder)
                    makeFolder(outputFolder);
                end
            end
            % Load to Harness updates the existing Signal Editor MAT file; Build Harness
            % rebuilds the ONLY generated harness for the selected model.
            existingHarness = string(savedHarnessFile());
            if (reload || updateAll) && (existingHarness == "" || ~isfile(existingHarness))
                error('BusHarnessApp:MissingHarness', ...
                    'No existing harness found. Use Build Harness first.');
            end
            mergedPaths = string(fullfile(outputFolder,'Testcases_Merged.xlsx'));
            selectedCases = allCases(ismember(excelNames,selected));
            [info, buildFailure, commandDiagnostics] = captureCommandDiagnostics(@generateHarness);
            if ~isempty(buildFailure)
                rethrow(buildFailure);
            end
            operationCommitted = true;
            runVerdicts(:) = "";
            setCancellable(false);
            % Remove only files generated by the previous merge naming
            % scheme, and only after the harness/MAT operation succeeds.
            removeLegacyMergedWorkbooks(merged, outputFolder, mergedFile);
            stepProgress(80,'Saving project metadata and refreshing UI');
            lastInfo = info;
            if coverageEnabled.Value
                syncHarnessCoverage(info.HarnessFile);
            end
            if ~isempty(projectRoot)
                [~, stem, extension] = fileparts(info.HarnessFile);
                project.HarnessName = info.Harness;
                [~, harnessFolder] = fileparts(fileparts(info.HarnessFile));
                project.HarnessFile = [harnessFolder '/' stem extension];
                project.ToolVersion = char(info.ToolVersion);
                if ~isempty(info.ScenarioFile)
                    [~, stem, extension] = fileparts(info.ScenarioFile);
                    project.ScenarioFile = [harnessFolder '/' stem extension];
                else
                    project.ScenarioFile = '';
                end
                writeProject(projectFile, project);
            end
            if reload
                setBuildMessages({'Reload Testcase Successful'; ...
                    sprintf('MAT scenarios updated: %d', total); ...
                    'Harness model: unchanged'; ...
                    'Fast Restart setting: unchanged'; ...
                    ['SimulationStatus at reload: ' char(info.SimulationStatusAtReload)]; ...
                    'MAT values verified on disk. Signal Editor runtime cache not verified.'; ...
                    'Check the next Run Test output to confirm the updated Value is used.'});
                addedExcel = excelNames(~ismember(excelNames,selected));
                if ~isempty(addedExcel)
                    appendLog( ...
                        {sprintf('%d new Excel testcase(s) not imported into MAT. Use Load Testcase to Harness.',numel(addedExcel))});
                end
            elseif updateAll
                setBuildMessages({'Load Testcase to Harness Successful'; ...
                    sprintf('Updated Signal Editor and Test Assessment with %d testcase(s)',total); ...
                    'Use Build Test to refresh Test Manager iterations.'});
            else
                setBuildMessages({'Build Harness Successful'; ...
                    char(sprintf('Testcase import successful: %d', total)); ...
                    'Testcase import fail: 0'});
                if ~isempty(info.FastRestartDisabled)
                    appendLog("Fast Restart disabled before rebuild: " + strjoin(info.FastRestartDisabled,", "));
                end
            end
            statusLabel.Text = char(operation + " successful");
            if reload && isfield(info,'AddedScenarios') && ~isempty(info.AddedScenarios)
                % New MAT scenarios need corresponding Test Manager iterations.
                % Do not silently run old iterations with an updated MAT list.
                appendLog( ...
                    {'New scenario added. Use Build Test to update iterations.'});
            end
            readTestcaseNames();
            % Test results/plots refer to the previous MAT data and become
            % stale after either a MAT update or a full harness rebuild.
            clearSignalView();
            reportResult = [];
            updateReportButton();
            removeTemp(mergedBackup);
            finishProgress(true,'Testcase operation completed');
        catch failure
            failedStage = string(progressText.Text);
            if ~operationCommitted && ~isempty(mergedFile)
                try
                    if isempty(mergedBackup)
                        removeTemp(mergedFile);
                    else
                        [restored, message] = movefile(mergedBackup, mergedFile, 'f');
                        if ~restored
                            error('BusHarnessApp:RestoreMerge', ...
                                'Cannot restore the merged workbook. Backup: %s. %s', mergedBackup, message);
                        end
                    end
                catch restoreFailure
                    failure = addCause(failure, restoreFailure);
                    % Leave the backup available for manual recovery.
                    mergedBackup = '';
                end
            end
            try
                removeTemp(mergedBackup);
            catch cleanupFailure
                failure = addCause(failure,cleanupFailure);
            end
            if strcmp(failure.identifier,'BusHarnessApp:Cancelled') && isempty(failure.cause)
                finishProgress(false,'Cancelled');
                setBuildMessages({char(operation + " Cancelled")});
                statusLabel.Text = char(operation + " cancelled");
                return
            end
            finishProgress(false,'Testcase operation failed');
            % Current implementation imports the selected testcases as one
            % atomic batch. On failure it does not claim partial successes.
            if reload
                setBuildMessages({'Reload Testcase Failed'; ...
                    'MAT update successful: 0'; ...
                    char(sprintf('MAT update fail: %d', total))});
            else
                setBuildMessages({char(operation + " Failed"); ...
                    'Testcase import successful: 0'; ...
                    char(sprintf('Testcase import fail: %d', total))});
            end
            statusLabel.Text = char(operation + " failed");
            appendLog(failedStage);
            appendLog(buildFailureLines(failure, 'Error'));
            diagnostics = [commandDiagnostics; stopDiagnosticCapture()];
            if ~isempty(diagnostics), appendLog(diagnostics); end
            saveHarnessErrorLog(operation,selected);
        end

        function generatedInfo = generateHarness()
            if reload
                publishMergedWorkbook();
                stepProgress(55,'Updating Signal Editor MAT');
                generatedInfo = createBusTestHarness(model, "", mergedPaths, outputFolder, "", existingHarness, @checkCancel);
            elseif updateAll
                stepProgress(30,'Checking Excel and updating the existing harness interface');
                generatedInfo = createBusTestHarness(model, "", mergedPaths, outputFolder, "", ...
                    existingHarness, @checkCancel, selectedCases, @publishMergedWorkbook, true);
            else
                stepProgress(30,'Checking Excel signals and values against the source model');
                generatedInfo = buildSingleHarness(model, mergedPaths, outputFolder, @checkCancel, ...
                    selectedCases, @publishMergedWorkbook);
            end
        end

        function publishMergedWorkbook()
            checkCancel();
            if any(strcmpi(excel(:), mergedPaths))
                error('BusHarnessApp:MergedWorkbook', ...
                    'Do not add the generated Testcases_Merged.xlsx as a testcase source.');
            end
            if isfile(mergedPaths)
                mergedBackup = [tempname(outputFolder) '.xlsx'];
                copyfile(mergedPaths, mergedBackup);
            end
            mergedFile = writeMergedWorkbook(merged, selected, outputFolder, excel, @checkCancel);
            if updateAll && ~reload
                stepProgress(55,'Excel validation passed. Updating harness ports and assessments');
            elseif ~reload
                stepProgress(55,'Excel validation passed. Building harness');
            end
        end
    end

    function buildTest(~, ~)
        if busy
            return
        end
        beginProgress('Build Test','Validating Signal Editor scenarios');
        setBusy(true);
        cleanup = onCleanup(@() setBusy(false)); %#ok<NASGU>
        stage = 'reading Signal Editor scenarios';
        tempFolder = '';
        backupFolder = '';
        originalFiles = {};
        backupFiles = {};
        destination = '';
        newInstalled = false;
        tf = [];
        try
            [harness, model, active, scenarios] = testHarnessScenarios(savedHarnessFile());
            scenarios = strtrim(string(scenarios(:)));
            if isempty(scenarios) || any(ismissing(scenarios)) || any(strlength(scenarios) == 0)
                error('BusHarnessApp:EmptyTestName', ...
                    'Signal Editor contains an empty scenario name.');
            end
            keys = lower(scenarios);
            [~, ~, group] = unique(keys, 'stable');
            counts = accumarray(group, 1);
            duplicateNames = scenarios(ismember(group, find(counts > 1)));
            if ~isempty(duplicateNames)
                error('BusHarnessApp:DuplicateIterationName', ...
                    'Duplicate Signal Editor scenario names: %s', ...
                    strjoin(cellstr(unique(duplicateNames, 'stable')), ', '));
            end
            if ~any(scenarios == string(active))
                error('BusHarnessApp:ActiveScenario', ...
                    'The active Signal Editor scenario is not in the available scenarios.');
            end
            folder = fullfile(projectRoot, 'output');
            if ~isfolder(folder)
                makeFolder(folder);
            end
            destination = fullfile(folder, [model '_Tests.mldatx']);
            % A project owns one MLDATX in output, never a numbered copy.
            existing = dir(fullfile(folder, '*.mldatx'));
            existing = existing(~[existing.isdir]);
            originalFiles = fullfile(folder, {existing.name});
            if ~isempty(originalFiles)
                choice = uiconfirm(app, ...
                    sprintf(['This project already contains %d Test Manager file(s).\n' ...
                    'Build Test will replace them with one file:\n%s\n\n' ...
                    'Replace the existing test file(s)?'], ...
                    numel(originalFiles), [model '_Tests.mldatx']), ...
                    'Replace Test Manager File', ...
                    'Options', {'Replace', 'Cancel'}, ...
                    'DefaultOption', 2, 'CancelOption', 2, 'Icon', 'warning');
                if ~strcmp(choice, 'Replace')
                    finishProgress(false,'Cancelled — existing Test Manager file unchanged');
                    testMessages = {'Build Test Cancelled'; ...
                        'Existing Test Manager file was not changed.'};
                    renderRunLog();
                    return
                end
            end
            testMessages = {'Building Test Manager file...'};
            renderRunLog();
            drawnow;
            % Build outside the project so a failed build cannot damage the
            % existing MLDATX and output/ never accumulates _2/_3 copies.
            tempFolder = tempname;
            [ok, message] = mkdir(tempFolder);
            if ~ok
                error('BusHarnessApp:TemporaryFolder', ...
                    'Cannot create a temporary Build Test folder: %s', message);
            end
            temporaryFile = fullfile(tempFolder, [model '_Tests.mldatx']);
            stepProgress(20,'Creating Test Manager test file');
            checkCancel();
            stage = 'creating temporary Test Manager file';
            tf = sltest.testmanager.TestFile(temporaryFile);
            stage = 'removing default Test Manager suite';
            initialSuites = getTestSuites(tf);
            for k = numel(initialSuites):-1:1
                remove(initialSuites(k));
            end
            stepProgress(40,'Creating test suite and iterations');
            checkCancel();
            stage = 'creating test suite';
            suite = createTestSuite(tf, [model '_TestSuite']);
            stage = 'creating simulation test cases and iterations';
            addScenarioTestCase(suite, model, harness, active, scenarios, @checkCancel);
            configureVerification(harness,integrationVerify.Value);
            stepProgress(65,'Saving and checking Test Manager file');
            checkCancel();
            stage = 'configuring coverage';
            syncHarnessCoverage(savedHarnessFile());
            applyCoverageSettings(tf);
            stage = 'saving temporary Test Manager file';
            saveToFile(tf);
            % Close the temporary Test Manager handle after saving. This
            % prevents MATLAB from keeping the temporary pathname active.
            close(tf);
            tf = [];
            if ~isfile(temporaryFile)
                error('BusHarnessApp:MissingTestFile', ...
                    'The temporary Test Manager file was not saved.');
            end
            stepProgress(80,'Installing Test Manager file');
            checkCancel();
            setCancellable(false);
            stage = 'replacing existing Test Manager file';
            backupFolder = tempname;
            [ok, message] = mkdir(backupFolder);
            if ~ok
                error('BusHarnessApp:BackupFolder', ...
                    'Cannot create the backup folder: %s', message);
            end
            % Close only the project-owned Test Manager files. Do not clear
            % unrelated Test Manager files from the MATLAB session.
            for k = 1:numel(originalFiles)
                oldTest = sltest.testmanager.TestFile(originalFiles{k});
                close(oldTest);
            end
            for k = 1:numel(originalFiles)
                [~, name, ext] = fileparts(originalFiles{k});
                backup = fullfile(backupFolder, [name ext]);
                [ok, message] = movefile(originalFiles{k}, backup);
                if ~ok
                    error('BusHarnessApp:BackupTestFile', ...
                        'Cannot back up %s: %s', originalFiles{k}, message);
                end
                backupFiles{end+1} = backup; %#ok<AGROW>
            end
            [ok, message] = movefile(temporaryFile, destination);
            if ~ok
                error('BusHarnessApp:InstallTestFile', ...
                    'Cannot install the new Test Manager file: %s', message);
            end
            newInstalled = true;
            stage = 'saving project Test Manager path';
            data = project;
            data.TestManagerFile = ['output/' model '_Tests.mldatx'];
            writeProject(projectFile, data);
            project = data;
            % The previous test results belong to the replaced MLDATX.
            reportResult = [];
            updateReportButton();
            % Old test files are deleted only after both build and project
            % metadata update succeed. Everything else is left untouched.
            if isfolder(backupFolder)
                % Backup cleanup is best effort: a successful project save
                % must not be rolled back because a temp folder is locked.
                try
                    rmdir(backupFolder, 's');
                    backupFolder = '';
                catch
                end
            end
            finishProgress(true,'Test Manager file created');
            testMessages = { ...
                'Build Test Successful'; ...
                sprintf('Test iterations created: %d', numel(scenarios))};
            renderRunLog();
        catch failure
            if ~isempty(tf)
                try
                    close(tf);
                catch cleanupError
                    failure = addCause(failure,cleanupError);
                end
            end
            if strcmp(failure.identifier,'BusHarnessApp:Cancelled') && isempty(failure.cause)
                finishProgress(false,'Cancelled');
                testMessages = {'Build Test Cancelled'};
                renderRunLog();
            else
                finishProgress(false,'Build Test failed: ' + string(stage));
                % Restore the exact previous MLDATX files if replacement or
                % project-metadata saving fails. Do not silently lose backups.
                restorationErrors = {};
                if newInstalled && isfile(destination)
                    try
                        delete(destination);
                    catch rollbackError
                        failure = addCause(failure,rollbackError);
                        restorationErrors{end+1} = rollbackError.message; %#ok<AGROW>
                    end
                end
                for k = 1:numel(backupFiles)
                    if isfile(backupFiles{k})
                        [ok, message] = movefile(backupFiles{k}, originalFiles{k});
                        if ~ok
                            restorationErrors{end+1} = message; %#ok<AGROW>
                        end
                    end
                end
                if ~isempty(backupFolder) && isfolder(backupFolder) && isempty(restorationErrors)
                    try
                        rmdir(backupFolder, 's');
                    catch cleanupError
                        failure = addCause(failure,cleanupError);
                    end
                end
                lines = [{'Build Test Failed'; ['Step: ' stage]}; buildFailureLines(failure, 'Error')];
                if ~isempty(restorationErrors)
                    lines{end+1} = ['Restore warning: ' strjoin(restorationErrors, '; ')];
                    lines{end+1} = ['Backup folder: ' backupFolder];
                end
                testMessages = lines;
                renderRunLog();
            end
        end
        if ~isempty(tempFolder) && isfolder(tempFolder)
            try
                rmdir(tempFolder, 's');
            catch cleanupError
                appendTestLog(buildFailureLines(cleanupError, 'Build Test temporary folder cleanup'));
            end
        end
    end

    function runSelectedTests(~, ~)
        runCases("");
    end

    function runCases(singleCase)
        if busy
            return
        end
        rows = testcaseList.Data;
        if any(singleCase ~= "")
            rows.Selected = ismember(rows.TestCase,singleCase);
        end
        if ~any(rows.Selected)
            appendTestLog('Run Test: Tick at least one test case.');
            uialert(app, 'Tick at least one test case.', 'Run Test');
            return
        end
        integration = verificationCode(integrationVerify.Value);
        beginProgress('Run Test','Preparing selected iterations');
        pendingReport = "";
        runningCases = true;
        cleanup = onCleanup(@finishCaseRun); %#ok<NASGU>
        clearSignalView();
        runVerdicts(rows.Selected) = "";
        setBusy(true);
        reportResult = [];
        updateReportButton();
        testMessages = {sprintf('Preparing iterations (Integration verify: %s)...',integrationVerify.Value)};
        runActiveLabel.Text = 'Testcase Running: —';
        renderRunLog();
        runStatusLabel.Text = 'Run status: Preparing';
        runElapsedLabel.Text = 'Run elapsed: 00:00:00';
        runCompileLabel.Text = 'Compile: not measured';
        runConfirmedCompileCount = NaN;
        runMonitorStarted = tic;
        runDiagnostics = strings(0,1);
        partialResults = {};
        selected = strings(0,1);
        drawnow;
        stopDiagnosticCapture = startDiagnosticCapture();
        diagnosticCleanup = onCleanup(stopDiagnosticCapture); %#ok<NASGU>
        try
            checkCancel();
            [harness, model, ~, scenarios] = testHarnessScenarios(savedHarnessFile());
            runMonitorHarness = char(harness);
            % Discover all reference levels BEFORE Test Manager runs.
            % Do not query a referenced model's compiled status: only the
            % harness is the top of the compiled model hierarchy.
            runHierarchy = compileHierarchySnapshot(harness);
            logModelReferenceHierarchy(runHierarchy);
            if runHierarchy.Available
                runCompileLabel.Text = 'Hierarchy: ' + ...
                    string(numel(runHierarchy.Models)) + ...
                    ' model(s) | compile count: unreported';
            else
                runCompileLabel.Text = 'Compile count: unreported';
            end
            names = harnessScenarioNames(rows.TestCase);
            selected = names(rows.Selected);
            if ~isequal(sort(names), sort(scenarios))
                error('BusHarnessApp:TestScenarios', ...
                    'The imported test list differs from Signal Editor. Refresh Excel or rebuild the harness.');
            end
            file = fullfile(projectRoot, project.TestManagerFile);
            requireFile(file, ".mldatx", 'Test Manager file');
            tf = sltest.testmanager.TestFile(file);
            suite = getTestSuiteByName(tf, [model '_TestSuite']);
            if isempty(suite)
                error('BusHarnessApp:TestSuite', 'The test suite is missing. Use Build Test.');
            end
            tc = getTestCaseByName(suite, model);
            if isempty(tc) || ~strcmp(getProperty(tc, 'Model'), harness)
                error('BusHarnessApp:TestModel', 'The test file targets a different harness. Use Build Test.');
            end
            iterations = getIterations(tc);
            iterationNames = strings(numel(iterations), 1);
            for k = 1:numel(iterations)
                iterationNames(k) = string(iterations(k).Name);
            end
            if ~isequal(sort(iterationNames), sort(scenarios))
                error('BusHarnessApp:TestIterations', 'The scenario list changed. Use Build Test to update the iterations.');
            end
            % Validate that the MAT linked to Signal Editor actually has
            % every selected scenario before running. Scenario changes are
            % applied by Test Manager iterations; this preflight does not
            % claim compilation reuse across independent run(tc) calls.
            stepProgress(15,'Checking MAT scenarios and iterations');
            checkCancel();
            tolerance = toleranceField.Value;
            floatingPaths = strings(0,1);
            toleranceBlock = getSimulinkBlockHandle([harness '/Absolute Tolerance']);
            if toleranceBlock >= 0 && strcmp(get_param(toleranceBlock,'Tag'),'BusHarnessAbsTolerance')
                floatingPaths = string(get_param(toleranceBlock,'UserData'));
                if str2double(get_param(toleranceBlock,'Value')) ~= tolerance
                    set_param(toleranceBlock,'Value',num2str(tolerance,17));
                end
            elseif tolerance > 0 && ~inputOnlyAssessment(harness)
                error('BusHarnessApp:LegacyTolerance','Use Load Testcase to Harness to add tolerance support before running.');
            end
            appendTestLog(sprintf('Floating-point absolute tolerance: %.15g',tolerance));
            verifyHarnessMatBeforeRun(savedHarnessFile(), selected, integration);
            configureVerification(harness,integrationVerify.Value);
            if logical(fastRestart.Value)
                appendTestLog("Smart Fast Restart: MAT scenarios verified; " + ...
                    "compiled-state reuse is controlled by Simulink Test Manager.");
            end
            % Apply coverage before logging saves the harness and Fast Restart starts.
            syncHarnessCoverage(savedHarnessFile());
            % Log model output ports for the Data/Output inspector.
            try
                loggingIssue = enableHarnessOutputLogging(harness);
                if ~isempty(loggingIssue)
                    appendTestLog(buildFailureLines(loggingIssue,'SignalLogging configuration reference'));
                end
            catch loggingFailure
                appendTestLog(buildFailureLines(loggingFailure, 'Output logging warning'));
            end
            % Ensure Test Manager does not disable model-marked signal logging.
            % Without this, getOutputRuns may legitimately contain no model data.
            try
                setProperty(tc,'SignalLogging',true);
            catch loggingSettingError
                appendTestLog(buildFailureLines(loggingSettingError, 'Model signal logging setting warning'));
            end
            % Explicitly request Model Under Test output ports in Test Manager,
            % not only line-level SignalLogging in the harness.
            try
                configureOutputLoggingForTest(tc,harness);
            catch outputConfigureError
                appendTestLog(buildFailureLines(outputConfigureError, 'Output capture configuration warning'));
            end
            stepProgress(30,'Configuring Test Manager and Fast Restart');
            checkCancel();
            applyRunSettings(tf, tc, harness);
            wasEnabled = false(size(iterations));
            for k = 1:numel(iterations)
                wasEnabled(k) = logical(iterations(k).Enabled);
            end
            restore = onCleanup(@() enableIterations(iterations, wasEnabled)); %#ok<NASGU>
            % One Test Manager run contains all selected iterations.
            % Keep Fast Restart managed by Test Manager for the group.
            enableIterations(iterations, ismember(iterationNames, selected));
            % Keep one progress row and update it as iteration results arrive.
            % run(tc) is synchronous: actual simulation completes before MATLAB
            % can report individual iteration outcomes through this UI.
            totalCount = numel(selected);
            appendTestLog("Running: 0/" + string(totalCount));
            if numel(singleCase) ~= 1 || singleCase == ""
                runActiveLabel.Text = 'Testcase Running: All selected';
            else
                runActiveLabel.Text = char("Testcase Running: " + singleCase);
            end
            progressRow = numel(testMessages);
            drawnow;
            setRunStatus('Running');
            stepProgress(40,'Running Test Manager (duration not measurable by API)');
            checkCancel();
            startRunMonitor(harness);
            % TestCase.run is synchronous. Timer callbacks can be delayed
            % while MATLAB is busy; the final elapsed time is authoritative.
            [result, runFailure, runDiagnostics, partialResults] = runTestManagerWithDiagnostics(tc,file);
            if ~isempty(runFailure)
                rethrow(runFailure);
            end
            stepProgress(75,'Test Manager finished; processing results');
            checkCancel();
            stopRunMonitor();
            runActiveLabel.Text = 'Testcase Running: Completed';
            setRunStatus('Processing results');
            latestReportResult = result;
            if isa(result, 'sltest.testmanager.ResultSet')
                result = getTestCaseResults(result);
            end
            passedCount = 0;
            failedCount = 0;
            incompleteCount = 0;
            disabledCount = 0;
            unknownCount = 0;
            processedCount = 0;
            runVerdicts(rows.Selected) = "incomplete";
            for k = 1:numel(result)
                logResultDiagnostics(result(k), "Test case " + string(result(k).Name));
                details = getIterationResults(result(k));
                for j = 1:numel(details)
                    checkCancel();
                    % TestIterationResult.Name is supported across releases.
                    iterationLabel = string(details(j).Name);
                    if strlength(strtrim(iterationLabel)) == 0
                        iterationLabel = "Iteration " + string(j);
                    end
                    iterationStatus = iterationOutcomeText(details(j).Outcome);
                    caseIndex = find(rows.Selected & names == iterationLabel,1);
                    if ~isempty(caseIndex)
                        switch lower(strtrim(iterationStatus))
                            case "passed"
                                runVerdicts(caseIndex) = "pass";
                            case "failed"
                                runVerdicts(caseIndex) = "fail";
                            otherwise
                                runVerdicts(caseIndex) = "incomplete";
                        end
                    end
                    appendTestLog(iterationLabel + ": " + iterationStatus);
                    % Per-iteration duration is provided by Test Manager;
                    % do not divide the total run duration between cases.
                    try
                        iterationSeconds = seconds(details(j).Duration);
                        if isfinite(iterationSeconds) && iterationSeconds >= 0
                            appendTestLog(sprintf('  Duration: %.0f s',iterationSeconds));
                        end
                    catch
                    end
                    % Release-specific compile diagnostics may appear in
                    % LogMessages. Only count explicit named models.
                    try
                        addCompileDiagnostics(details(j).LogMessages);
                    catch
                    end
                    try
                        timing = getTimingInfo(details(j));
                        initSec = double(timing.SimulationInitialization);
                        if isfinite(initSec)
                            appendTestLog(sprintf('  Simulation initialization: %.1f s',initSec));
                        end
                    catch
                    end
                    switch lower(strtrim(iterationStatus))
                        case "passed"
                            passedCount = passedCount + 1;
                        case "failed"
                            failedCount = failedCount + 1;
                        case "incomplete"
                            incompleteCount = incompleteCount + 1;
                        case "disabled"
                            disabledCount = disabledCount + 1;
                        otherwise
                            unknownCount = unknownCount + 1;
                    end
                    logResultDiagnostics(details(j), iterationLabel);
                    processedCount = processedCount + 1;
                    % The count represents results processed, not live
                    % simulation progress (run(tc) is a blocking call).
                    updateTestLogLine(progressRow, "Running: " + ...
                        string(min(processedCount, totalCount)) + "/" + string(totalCount));
                    drawnow;
                end
            end
            if processedCount < totalCount
                incompleteCount = incompleteCount + (totalCount - processedCount);
                appendTestLog("Warning: Missing results for " + ...
                    string(totalCount - processedCount) + " selected iteration(s).");
            end
            summary = "Test Result: " + string(passedCount) + " Pass | " + ...
                string(failedCount) + " Fail";
            if incompleteCount > 0
                summary = summary + " | " + string(incompleteCount) + " Incomplete";
            end
            if disabledCount > 0
                summary = summary + " | " + string(disabledCount) + " Disabled";
            end
            if unknownCount > 0
                summary = summary + " | " + string(unknownCount) + " Unknown";
            end
            appendTestLog(summary);
            runHadFailures = failedCount > 0 || incompleteCount > 0 || unknownCount > 0;
            if runHadFailures
                setRunStatus('Completed with Failures');
            else
                setRunStatus('Completed');
            end
            appendTestLog(sprintf('Run elapsed: %s',formatElapsedHMS(toc(runMonitorStarted))));
            % Keep compile hierarchy information in the monitor header / startup
            % diagnostics, not in the end-of-run testcase summary.
            % Only completed runs have reportable Test Manager results.
            checkCancel();
            setCancellable(false);
            if processedCount > 0
                reportResult = latestReportResult;
            end
            stepProgress(90,'Refreshing Data viewer and report controls');
            updateReportButton();
            % Populate the Data inspector from actual iteration results.
            try
                [recorded, captureErrors] = collectDataResults(result, selected, integration, harness);
                if ~isempty(captureErrors), appendTestLog(captureErrors); end
                scenarioPath = fullfile(projectRoot,project.ScenarioFile);
                % Prefer the MAT actually attached to the Signal Editor.
                try
                    [~,harnessName] = fileparts(harness);
                    linkedFile = get_param([harnessName '/Signal Editor'],'Filename');
                    if isfile(linkedFile), scenarioPath = linkedFile; end
                catch
                end
                % Keep all selected testcases visible even on MATLAB releases
                % which do not expose per-iteration SDI output runs.
                existing = string({recorded.Name});
                for selectedName = reshape(string(selected),1,[])
                    if ~any(existing == selectedName)
                        recorded(end+1,1) = struct('Name',char(selectedName), ...
                            'Status','Unknown','OutputStatus','Unknown', ...
                            'Signals',struct('Name',{},'Time',{},'Data',{}), ...
                            'Diagnostic','No Test Manager iteration result for this testcase.'); %#ok<AGROW>
                    end
                end
                for recordedIndex=1:numel(recorded)
                    if isempty(recorded(recordedIndex).Signals)
                        appendTestLog("Output Model missing [" + ...
                            string(recorded(recordedIndex).Name) + "]: " + ...
                            string(recorded(recordedIndex).Diagnostic));
                    end
                end
                dataViewer.setResults(recorded, scenarioPath, modelSampleTime(harness), integration, tolerance, floatingPaths);
            catch dataFailure
                appendTestLog(buildFailureLines(dataFailure, 'Data viewer'));
            end
            simDiagnostics = stopDiagnosticCapture();
            if runHadFailures
                runDiagnostics = [runDiagnostics; simDiagnostics];
                if ~isempty(runDiagnostics), appendTestLog(runDiagnostics); end
                saveRunErrorLog(selected);
            end
        catch failure
            runDiagnostics = [runDiagnostics; stopDiagnosticCapture()];
            if strcmp(failure.identifier,'BusHarnessApp:Cancelled') && isempty(failure.cause)
                stopRunMonitor();
                testMessages = {'Run Test Cancelled'};
                runActiveLabel.Text = 'Testcase Running: Cancelled';
                setRunStatus('Cancelled');
                renderRunLog();
                finishProgress(false,'Cancelled');
                return
            end
            failedStage = string(progressText.Text);
            finishProgress(false,'Run Test failed');
            stopRunMonitor();
            runActiveLabel.Text = 'Testcase Running: Error';
            setRunStatus('Error');
            appendTestLog(failedStage);
            appendTestLog(buildFailureLines(failure, 'Run Test failed'));
            if ~isempty(runDiagnostics), appendTestLog(runDiagnostics); end
            for k = 1:numel(partialResults)
                try
                    item = partialResults{k};
                    logResultDiagnostics(item, "Partial test case " + string(item.Name));
                    details = getIterationResults(item);
                    for j = 1:numel(details)
                        logResultDiagnostics(details(j), "Partial iteration " + string(details(j).Name));
                    end
                catch diagnosticFailure
                    appendTestLog(buildFailureLines(diagnosticFailure,'Could not read partial results'));
                end
            end
            if isempty(failure.cause) && isempty(runDiagnostics) && isempty(partialResults) && ...
                    contains(failure.message,'due to multiple causes','IgnoreCase',true)
                appendTestLog('Simulink returned only the summary. It provided no child exception or captured diagnostic for this run.');
            end
            appendTestLog(sprintf('Run elapsed before error: %s',formatElapsedHMS(toc(runMonitorStarted))));
            saveRunErrorLog(selected);
        end
        stopRunMonitor();
        if progressActive
            finishProgress(true,'Run Test finished');
        end
    end

    function finishCaseRun()
        % Publish the final tree on every exit, including cancellation and errors.
        % Drain clicks queued by the synchronous Test Manager call before
        % publishing a new tree revision through the same uihtml channel.
        drawnow;
        runningCases = false;
        requested = pendingReport;
        pendingReport = "";
        setBusy(false);
        if requested == "", return; end
        try
            names = testcaseList.Data.TestCase;
            idx = find(names == requested,1);
            if isempty(idx), return; end
            scenarios = harnessScenarioNames(names);
            dataViewer.report(scenarios(idx),requested);
        catch failure
            appendTestLog(buildFailureLines(failure,'View Report'));
        end
    end

    function saveRunErrorLog(selected)
        context = ["Harness: " + string(project.HarnessFile); ...
            "Test Manager file: " + string(project.TestManagerFile); ...
            "Integration verify: " + string(integrationVerify.Value)];
        saveOperationErrorLog("Run Test",testMessages,@appendTestLog,context,selected);
    end

    function saveHarnessErrorLog(operation,selected)
        context = ["Model: " + string(modelPath); ...
            "Testcase workbook: " + string(excelPaths(:)); ...
            "Common workbook: " + string(commonPaths(:))];
        saveOperationErrorLog(operation,buildMessages,@appendLog,context,selected);
    end

    function saveOperationErrorLog(operation,logText,append,context,selected)
        if isempty(projectRoot), return; end
        try
            logHeader = [operation + " error log"; ...
                "Time: " + string(datetime('now','Format','yyyy-MM-dd HH:mm:ss Z','TimeZone','local')); ...
                "Simulink Testing: " + string(simulinkTestingVersion()); ...
                "MATLAB: " + string(version); ...
                "Project: " + string(projectFile); context];
            if ~isempty(selected)
                logHeader(end+1,1) = "Selected testcases: " + join(selected(:).',", ");
            end
            path = writeOperationErrorLog(projectRoot,[logHeader; ""; string(logText(:))]);
            append("Error log saved: " + string(path));
        catch failure
            append(buildFailureLines(failure,"Could not save " + operation + " error log"));
        end
    end

    function logResultDiagnostics(result, label)
        fields = ["CauseOfFailure", "ErrorMessages"];
        if any(iterationOutcomeText(result.Outcome) == ["Failed","Incomplete"])
            fields(end+1) = "LogMessages";
        end
        entries = strings(0,1);
        for field = fields
            if ~isprop(result, char(field)), continue; end
            try
                messages = string(result.(char(field)));
                messages = messages(:);
                messages = messages(~ismissing(messages) & strlength(strtrim(messages)) > 0);
                for j = 1:numel(messages)
                    lines = reshape(splitlines(messages(j)),[],1);
                    entries = [entries; label + " [" + field + "]: " + lines(1); ...
                        "  " + reshape(lines(2:end),[],1)]; %#ok<AGROW>
                end
            catch failure
                entries = [entries; string(buildFailureLines(failure, ...
                    label + " — could not read " + field))]; %#ok<AGROW>
            end
        end
        if ~isempty(entries)
            appendTestLog(entries);
        end
    end

    function renderRunLog(buildFirst)
        % Render escaped text, bold individual outcome lines in the same log.
        if ~isgraphics(richRunLog), return; end
        if nargin < 1, buildFirst = false; end
        build = buildMessages;
        run = string(testMessages(:));
        if ~isempty(build), build = ["[Harness]"; build]; end
        if ~isempty(run), run = ["[Test]"; run]; end
        if buildFirst
            lines = [build; run];
        else
            lines = [run; build];
        end
        if isempty(lines), lines = "Ready."; end
        paragraphs = strings(numel(lines),1);
        for ii = 1:numel(lines)
            value = char(lines(ii));
            safe = strrep(value,'&','&amp;');
            safe = strrep(safe,'<','&lt;');
            safe = strrep(safe,'>','&gt;');
            safe = strrep(safe,'"','&quot;');
            trimmed = strtrim(value);
            if any(strcmp(trimmed,{'[Harness]','[Test]'}))
                paragraphs(ii) = "<div style='font-weight:700;color:#174d83'>" + string(safe) + "</div>";
            elseif ~isempty(regexp(trimmed,'^.+:\s+(Passed|Failed|Pass|Fail)$','once'))
                if ~isempty(regexp(trimmed,':\s+(Passed|Pass)$','once'))
                    color = '#16743a';
                else
                    color = '#bb2a2a';
                end
                paragraphs(ii) = "<div style='font-weight:700;color:" + ...
                    color + "'>" + string(safe) + "</div>";
            else
                paragraphs(ii) = "<div>" + string(safe) + "</div>";
            end
        end
        richRunLog.HTMLSource = "<div style='font:12px Consolas,monospace;" + ...
            "white-space:pre-wrap;overflow-wrap:anywhere;padding:4px;" + ...
            "line-height:1.45'>" + join(paragraphs,"") + "</div>";
    end

    function setRunStatus(status)
        if ~isgraphics(app), return; end
        runStatusLabel.Text = 'Run status: ' + string(status);
        switch lower(string(status))
            case {"error","failed","completed with failures"}
                runStatusLabel.FontColor = [0.8 0.17 0.15];
            case {"completed","passed"}
                runStatusLabel.FontColor = [0.12 0.52 0.28];
            case {"running","compiling","initializing","processing results"}
                runStatusLabel.FontColor = blue;
            otherwise
                runStatusLabel.FontColor = muted;
        end
        drawnow limitrate nocallbacks;
    end

    function startRunMonitor(harness)
        stopRunMonitor();
        runMonitorHarness = char(harness);
        runMonitorLastState = '';
        runMonitorCompileEvents = strings(0,1);
        runMonitorRunning = true;
        runMonitorTimer = timer('ExecutionMode','fixedSpacing', ...
            'Period',1,'BusyMode','drop', ...
            'TimerFcn',@(~,~) updateRunMonitor());
        start(runMonitorTimer);
        updateRunMonitor();
    end

    function updateRunMonitor()
        if ~runMonitorRunning || ~isgraphics(app), return; end
        if ~isempty(runMonitorStarted)
            runElapsedLabel.Text = sprintf('Run elapsed: %s',formatElapsedHMS(toc(runMonitorStarted)));
        end
        try
            [~,name] = fileparts(runMonitorHarness);
            state = char(get_param(name,'SimulationStatus'));
            if cancelRequested
                if any(strcmpi(state,{'running','paused','restarting'}))
                    set_param(name,'SimulationCommand','stop');
                end
                return
            end
            if ~strcmpi(state,runMonitorLastState)
                runMonitorLastState = state;
                % State transitions still drive status/compile tracking,
                % but frequent Fast Restart transitions stay out of Execution Log.
                switch lower(state)
                    case {'initializing','compiling'}
                        setRunStatus('Compiling / ' + string(state));
                        if ~any(runMonitorCompileEvents == string(name))
                            runMonitorCompileEvents(end+1) = string(name);
                            appendTestLog('Compile state observed: ' + string(name));
                        end
                    case 'compiled'
                        setRunStatus('Compiled (Fast Restart)');
                    case {'running','restarting','paused','stopping'}
                        setRunStatus(state);
                    otherwise
                        % Do not mislabel the run as complete just because
                        % a Fast Restart model is temporarily compiled.
                end
            end
        catch
            % Simulink/Model Reference versions differ in status support.
        end
        if isnan(runConfirmedCompileCount)
            if runHierarchy.Available
                runCompileLabel.Text = 'Hierarchy: ' + ...
                    string(numel(runHierarchy.Models)) + ...
                    ' model(s) | compile count: unreported';
            else
                runCompileLabel.Text = 'Compile count: unreported';
            end
        end
    end

    function stopRunMonitor()
        runMonitorRunning = false;
        if ~isempty(runMonitorTimer)
            try
                if isvalid(runMonitorTimer)
                    stop(runMonitorTimer);
                    delete(runMonitorTimer);
                end
            catch
            end
            runMonitorTimer = [];
        end
        if ~isempty(runMonitorStarted) && isgraphics(app)
            runElapsedLabel.Text = sprintf('Run elapsed: %s',formatElapsedHMS(toc(runMonitorStarted)));
        end
    end

    function addCompileDiagnostics(messages)
        texts = string(messages);
        for ii = 1:numel(texts)
            msg = texts(ii);
            if contains(lower(msg),'compil')
                appendTestLog('  Compile log: ' + msg);
                % Only log diagnostics as a factual count if the source
                % message explicitly says a number of models was compiled.
                numericCount = regexp(char(msg), ...
                    '(?i)(\d+)\s+models?\s+(?:were\s+)?compiled', ...
                    'tokens','once');
                if ~isempty(numericCount)
                    runConfirmedCompileCount = str2double(numericCount{1});
                    runCompileLabel.Text = "Compiled: " + string(numericCount{1}) + ...
                        ' (Test Manager log)';
                end
            end
        end
    end

    function logModelReferenceHierarchy(snapshot)
        % A dependency list is not proof that each model was compiled.
        if ~snapshot.Available
            appendTestLog('Model reference hierarchy unavailable: ' + ...
                string(snapshot.Diagnostic));
            return
        end
        appendTestLog('Model hierarchy: ' + string(numel(snapshot.Models)) + ...
            ' unique model(s) including top, ' + ...
            string(numel(snapshot.Blocks)) + ' Model Reference block(s)');
        for modelIndex = 1:numel(snapshot.Models)
            currentName = snapshot.Models(modelIndex);
            if modelIndex == 1
                appendTestLog('  [Top] ' + currentName);
            else
                appendTestLog('  [Referenced] ' + currentName + ...
                    ' (compile not independently verified)');
            end
        end
        for blockIndex = 1:numel(snapshot.Blocks)
            appendTestLog('  Model block: ' + snapshot.Blocks(blockIndex));
        end
    end

    function desc = compileCountDescription()
        if ~isnan(runConfirmedCompileCount)
            desc = string(runConfirmedCompileCount) + ' (Test Manager log)';
        else
            desc = 'not reported by Test Manager (' + ...
                string(numel(runMonitorCompileEvents)) + ...
                ' top-model init/compile status observation(s); not a compile total)';
        end
    end

    function updateReportButton()
        % Report export requires a completed run.
        available = ~isempty(reportResult) && ~isempty(projectRoot);
        genReportButton.Enable = matlab.lang.OnOffSwitchState(available && ~busy);
    end

    function openReportDialog(~, ~)
        if busy || isempty(reportResult) || isempty(projectRoot)
            return
        end
        % The native Test Manager Report dialog is not exposed by a
        % documented public MATLAB API. This dialog uses the supported
        % sltest.testmanager.report() API with equivalent common options.
        restorePin = suspendWindowPin(); %#ok<NASGU>
        dlg = uifigure('Name', 'Generate Test Report', 'WindowStyle', 'modal', ...
            'Position', [280 180 500 510], 'Resize', 'off');
        grid = uigridlayout(dlg, [11 2], ...
            'RowHeight', {30,30,30,30,30,30,30,30,30,'1x',38}, ...
            'ColumnWidth', {173,'1x'}, 'RowSpacing', 7, ...
            'Padding', [16 13 16 14]);
        uilabel(grid, 'Text', 'File format');
        format = uidropdown(grid, 'Items', {'PDF (.pdf)', 'Word (.docx)', 'HTML archive (.zip)'}, ...
            'Value', 'PDF (.pdf)');
        uilabel(grid, 'Text', 'Include test results');
        included = uidropdown(grid, 'Items', {'All results', 'Passed only', 'Failed only'}, ...
            'Value', 'All results');
        uilabel(grid, 'Text', 'Report title');
        titleField = uieditfield(grid, 'text', 'Value', 'Simulink Test Results');
        uilabel(grid, 'Text', 'Author');
        authorField = uieditfield(grid, 'text', 'Value', '');
        uilabel(grid, 'Text', 'Simulation signal plots');
        signalPlots = uicheckbox(grid, 'Text', 'Include', 'Value', false);
        uilabel(grid, 'Text', 'Comparison signal plots');
        comparisonPlots = uicheckbox(grid, 'Text', 'Include', 'Value', true);
        uilabel(grid, 'Text', 'Error messages');
        errorMessages = uicheckbox(grid, 'Text', 'Include', 'Value', true);
        uilabel(grid, 'Text', 'Coverage results');
        coverageResults = uicheckbox(grid, 'Text', 'Include (if recorded)', 'Value', false);
        uilabel(grid, 'Text', 'Open after generating');
        launchReport = uicheckbox(grid, 'Text', 'Yes', 'Value', true);
        note = uilabel(grid, 'Text', ['Output folder: ' fullfile(projectRoot, 'output')], ...
            'WordWrap', 'on', 'FontColor', muted);
        note.Layout.Row = 10;
        note.Layout.Column = [1 2];
        buttons = uigridlayout(grid, [1 3], ...
            'ColumnWidth', {'1x',110,110}, 'Padding', [0 0 0 0]);
        buttons.Layout.Row = 11;
        buttons.Layout.Column = [1 2];
        uibutton(buttons, 'Text', 'Open Test Manager', ...
            'ButtonPushedFcn', @openTestManager);
        uibutton(buttons, 'Text', 'Cancel', ...
            'ButtonPushedFcn', @cancelReport);
        dlg.CloseRequestFcn = @cancelReport;
        uibutton(buttons, 'Text', 'Generate', 'BackgroundColor', blue, ...
            'FontColor', [1 1 1], 'ButtonPushedFcn', @generateReport);
        uiwait(dlg);

        function openTestManager(~, ~)
            try
                sltest.testmanager.view;
            catch failure
                appendTestLog(buildFailureLines(failure, 'Could Not Open Test Manager'));
                uialert(dlg,failure.message,'Could Not Open Test Manager');
            end
        end

        function cancelReport(~, ~)
            if busy
                requestCancel([], []);
            else
                delete(dlg);
            end
        end

        function generateReport(~, ~)
            if busy || isempty(reportResult) || ~isvalid(dlg)
                return
            end
            formats = {'.pdf', '.docx', '.zip'};
            formatNames = {'PDF (.pdf)', 'Word (.docx)', 'HTML archive (.zip)'};
            ext = formats{strcmp(format.Value, formatNames)};
            resultLabels = {'All results','Passed only','Failed only'};
            idx = find(strcmp(included.Value, resultLabels), 1, 'first') - 1;
            [~, projectName] = fileparts(projectFile);
            if isempty(projectName)
                projectName = 'SimulinkTest';
            end
            destinationFolder = fullfile(projectRoot, 'output');
            if ~isfolder(destinationFolder)
                mkdir(destinationFolder);
            end
            filePath = fullfile(destinationFolder, [projectName '_TestReport' ext]);
            if isfile(filePath)
                choice = uiconfirm(dlg, ...
                    'The report already exists. Replace it?', ...
                    'Replace Report', 'Options', {'Replace','Cancel'}, ...
                    'DefaultOption', 2, 'CancelOption', 2, 'Icon', 'warning');
                if ~strcmp(choice, 'Replace')
                    return
                end
            end
            beginProgress('Gen Report','Exporting Test Manager report');
            setBusy(true);
            restoreBusy = onCleanup(@() setBusy(false)); %#ok<NASGU>
            tempReport = [tempname(destinationFolder) ext];
            reportCleanup = onCleanup(@() removeTemp(tempReport)); %#ok<NASGU>
            openAfterExport = logical(launchReport.Value);
            try
                checkCancel();
                sltest.testmanager.report(reportResult, tempReport, ...
                    'IncludeTestResults', idx, ...
                    'Title', char(titleField.Value), ...
                    'Author', char(authorField.Value), ...
                    'IncludeSimulationSignalPlots', logical(signalPlots.Value), ...
                    'IncludeComparisonSignalPlots', logical(comparisonPlots.Value), ...
                    'IncludeErrorMessages', logical(errorMessages.Value), ...
                    'IncludeCoverageResult', logical(coverageResults.Value), ...
                    'LaunchReport', false);
                checkCancel();
                setCancellable(false);
                if ~isfile(tempReport)
                    error('BusHarnessApp:MissingReport', ...
                        'Test Manager did not produce the expected report file.');
                end
                [installed, message] = movefile(tempReport, filePath, 'f');
                if ~installed
                    error('BusHarnessApp:InstallReport','%s',message);
                end
                finishProgress(true,'Report saved');
                appendTestLog('Gen Report Successful: ' + string(filePath));
                delete(dlg);
                if openAfterExport
                    try
                        if ispc
                            winopen(filePath);
                        else
                            open(filePath);
                        end
                    catch openError
                        appendTestLog(buildFailureLines(openError, 'Report saved. Could not open'));
                    end
                end
            catch reportError
                if strcmp(reportError.identifier,'BusHarnessApp:Cancelled')
                    finishProgress(false,'Cancelled');
                    appendTestLog('Gen Report Cancelled');
                    delete(dlg);
                    return
                end
                finishProgress(false,'Report export failed');
                appendTestLog(buildFailureLines(reportError, 'Gen Report Failed'));
                uialert(dlg, reportError.message, 'Gen Report Failed');
            end
        end
    end

    function name = iterationOutcomeText(outcome)
        % TestIterationResult.Outcome can be numeric (0..3).
        % Translate it to a readable status without affecting test execution.
        if isnumeric(outcome)
            switch double(outcome)
                case 0
                    name = "Disabled";
                case 1
                    name = "Incomplete";
                case 2
                    name = "Passed";
                case 3
                    name = "Failed";
                otherwise
                    name = "Unknown (" + string(outcome) + ")";
            end
        else
            name = string(outcome);
        end
    end

    function onCoverageChanged(~, event)
        if busy, return; end
        updateCoverageVisibility();
        file = savedHarnessFile();
        if isempty(file) || ~isfile(file), return; end
        try
            syncHarnessCoverage(file);
        catch failure
            coverageEnabled.Value = event.PreviousValue;
            updateCoverageVisibility();
            lines = buildFailureLines(failure,'Harness coverage');
            appendTestLog(lines);
            saveOperationErrorLog("Harness coverage",lines,@appendTestLog, ...
                "Harness: " + string(file),strings(0,1));
            uialert(app,failure.message,'Harness coverage');
        end
    end

    function syncHarnessCoverage(file)
        [name,setting,source,sourceSetting,notes] = setHarnessCoverage(file,logical(coverageEnabled.Value),modelPath);
        appendTestLog("Harness coverage [" + string(name) + "]: " + string(setting));
        appendTestLog("Model Under Test coverage [" + string(source) + "]: " + string(sourceSetting));
        if ~isempty(notes), appendTestLog(notes); end
    end

    function updateCoverageVisibility()
        if coverageEnabled.Value
            metricGrid.Visible = 'on';
            runOptions.RowHeight = {22, 26, 26, 26, 22, 108};
        else
            metricGrid.Visible = 'off';
            runOptions.RowHeight = {22, 26, 26, 26, 22, 0};
        end
    end

    function observeFastRestart(baselineOnly)
        % Observe only the current harness. Never load a model or write to
        % Test Manager from the timer. Run Test applies the checkbox value.
        if busy || ~isgraphics(app) || ~isvalid(fastRestart), return; end
        try
            file = char(savedHarnessFile());
            [~,name] = fileparts(file);
            if isempty(file) || ~bdIsLoaded(name) || ~strcmpi(get_param(name,'FileName'),file)
                restartFile = '';
                return
            end
            enabled = strcmpi(get_param(name,'FastRestart'),'on');
            % A newly loaded model normally starts off. Preserve a saved
            % preference until the user changes the live model setting.
            changed = enabled;
            if strcmpi(restartFile,file)
                changed = enabled ~= restartState;
            end
            if ~baselineOnly && changed && fastRestart.Value ~= enabled
                fastRestart.Value = enabled;
            end
            restartState = enabled;
            restartFile = file;
            restartError = '';
        catch failure
            if ~strcmp(restartError,failure.message)
                restartError = failure.message;
                appendTestLog(buildFailureLines(failure,'Read harness Fast Restart'));
            end
        end
    end

    function onFastRestartChanged(~, ~)
        % Sync both the loaded harness model and Test Manager immediately.
        % If a harness/test file has not been built yet, Run Test will apply
        % the selected value once the files are available.
        if busy
            return
        end
        requested = logical(fastRestart.Value);
        harnessFile = savedHarnessFile();
        if isempty(harnessFile) || ~isfile(harnessFile)
            return
        end
        previous = ~requested;
        modelName = '';
        try
            [modelName, previous] = setHarnessFastRestart(harnessFile, requested);
            observeFastRestart(true);
            applyFastRestartToTestManager(requested, modelName);
        catch err
            % If the Test Manager setting fails, restore the harness and
            % checkbox rather than leaving two different restart modes.
            if ~isempty(modelName)
                try
                    set_param(modelName, 'FastRestart', fastRestartText(previous));
                catch restoreError
                    err = addCause(err,restoreError);
                end
            end
            appendTestLog(buildFailureLines(err, 'Cannot synchronize Fast Restart'));
            fastRestart.Value = previous;
            observeFastRestart(true);
            uialert(app, sprintf('Cannot synchronize Fast Restart: %s', err.message), ...
                'Fast Restart');
        end
    end

    function applyFastRestartToTestManager(enabled, harnessName)
        if isempty(projectRoot) || isempty(project.TestManagerFile)
            return
        end
        testFile = fullfile(projectRoot, project.TestManagerFile);
        if ~isfile(testFile)
            return
        end
        tfSync = sltest.testmanager.TestFile(testFile);
        [~, modelName] = fileparts(char(modelPath));
        suiteSync = getTestSuiteByName(tfSync, [modelName '_TestSuite']);
        if isempty(suiteSync)
            error('BusHarnessApp:FastRestartSuite', ...
                'Test Manager suite was not found; use Build Test.');
        end
        tcSync = getTestCaseByName(suiteSync, modelName);
        if isempty(tcSync) || ~strcmp(char(string(getProperty(tcSync, 'Model'))), harnessName)
            error('BusHarnessApp:FastRestartCase', ...
                'Test Manager case targets a different harness; use Build Test.');
        end
        setProperty(tcSync, 'FastRestart', logical(enabled));
        saveToFile(tfSync);
    end

    function applyCoverageSettings(tf)
        recordCoverage = coverageEnabled.Value;
        metrics = metricCodes([metricOptions.Value]);
        if recordCoverage && isempty(metrics)
            error('BusHarnessApp:CoverageMetrics', 'Select at least one coverage metric.');
        end
        coverage = getCoverageSettings(tf);
        if recordCoverage
            coverage.MetricSettings = string(metrics);
        end
        coverage.RecordCoverage = recordCoverage;
        coverage.MdlRefCoverage = recordCoverage;
    end

    function applyRunSettings(tf, tc, harness)
        applyCoverageSettings(tf);
        % Apply to the actual harness as well as the iteration test case.
        % The output logging setup runs before this step, so it can still
        % modify the model before enabling Fast Restart.
        setHarnessFastRestart(savedHarnessFile(), logical(fastRestart.Value));
        setProperty(tc, 'FastRestart', fastRestart.Value, 'SimulationMode', simulationMode.Value);
        % Save settings before restricting the enabled iterations for this run.
        saveToFile(tf);
        appendTestLog("Simulation: " + string(simulationMode.Value) + ...
            " | Fast Restart: " + string(fastRestart.Value) + ...
            " | Coverage: " + string(coverageEnabled.Value));
    end

    function appendTestLog(line)
        lines = string(line);
        lines = regexprep(lines,'(?i)<a\s+[^>]*>(.*?)</a>','$1');
        testMessages = [string(testMessages(:)); lines(:)];
        renderRunLog();
    end

    function updateTestLogLine(rowIndex, line)
        % Progress indices refer only to the current test operation.
        logLines = string(testMessages(:));
        if rowIndex >= 1 && rowIndex <= numel(logLines)
            logLines(rowIndex) = string(line);
            testMessages = logLines;
            renderRunLog();
        end
    end

    function beginProgress(operation,description)
        % A stage-based progress bar. Synchronous Matlab operations have
        % no granular callback, so do not claim percentage within a stage.
        progressTask = char(string(operation));
        progressActive = true;
        setCancellable(true);
        stepProgress(0,description);
    end

    function requestCancel(~, ~)
        if ~busy || ~cancelEnabled || cancelRequested, return; end
        cancelRequested = true;
        setCancellable(false);
        stepProgress(progressBar.Value,'Cancelling at the next safe point…');
        if runMonitorRunning
            setRunStatus('Cancelling');
            updateRunMonitor();
        end
    end

    function checkCancel()
        drawnow;
        if cancelRequested
            error('BusHarnessApp:Cancelled','Operation cancelled.');
        end
    end

    function setCancellable(enabled)
        cancelEnabled = enabled;
        settingTask = any(strcmp(progressTask, ...
            {'Build Harness','Reload Testcase','Load Testcase to Harness'}));
        settingCancelButton.Enable = matlab.lang.OnOffSwitchState(enabled && settingTask);
        runCancelButton.Enable = matlab.lang.OnOffSwitchState(enabled && ~settingTask);
    end

    function updateBuildClock()
        if ~isempty(buildClock) && isgraphics(buildElapsedLabel)
            buildElapsedLabel.Text = sprintf('Build elapsed: %s',formatElapsedHMS(toc(buildClock)));
        end
    end

    function stopBuildClock()
        updateBuildClock();
        if ~isempty(buildTimer)
            delete(buildTimer);
            buildTimer = [];
        end
        buildClock = [];
    end

    function stepProgress(percent,description)
        if ~isgraphics(app), return; end
        value = min(100,max(0,double(percent)));
        progressBar.Value = value;
        progressPercent.Text = sprintf('%.0f%%',value);
        progressText.Text = char(string(progressTask) + ' — ' + string(description));
        drawnow limitrate nocallbacks;
    end

    function finishProgress(succeeded,description)
        if ~progressActive, return; end
        progressActive = false;
        setCancellable(false);
        if ~succeeded && strcmp(testLog.Visible,'off'), toggleLog([],[]); end
        if succeeded
            stepProgress(100,description);
        else
            % Preserve the last verified milestone, not a false 100%.
            stepProgress(progressBar.Value,description);
        end
    end

    function setBusy(value)
        if ~value && progressActive
            finishProgress(false,'Stopped before completion');
        end
        if value, observeFastRestart(false); end
        if value && strcmp(settings.Visible,'on'), hideSettings([],[]); end
        wasBusy = busy;
        busy = value;
        % A rebuild can intentionally turn off Fast Restart. Record that
        % state without changing the preference for the next run.
        if wasBusy && ~value, observeFastRestart(true); end
        cancelRequested = false;
        enabled = matlab.lang.OnOffSwitchState(~value);
        modelField.Enable = enabled;
        excelList.Enable = enabled;
        commonList.Enable = enabled;
        hasHarness = isfile(savedHarnessFile());
        reloadButton.Enable = matlab.lang.OnOffSwitchState(~value && hasHarness);
        buildTestButton.Enable = matlab.lang.OnOffSwitchState(~value && hasHarness);
        hasTestFile = ~isempty(project.TestManagerFile) && ...
            isfile(fullfile(projectRoot, project.TestManagerFile));
        runTestButton.Enable = matlab.lang.OnOffSwitchState(~value && hasHarness && hasTestFile);
        updateReportButton();
        if value
            testcaseSelectAll.Enable = 'off';
            testcaseList.Enable = 'off';
            renderRunTestcaseRows();
        else
            testcaseList.Enable = 'on';
            renderRunTestcaseRows();
            refreshSelectAllButtons();
        end
        fastRestart.Enable = enabled;
        toleranceField.Enable = enabled;
        integrationVerify.Enable = enabled;
        simulationMode.Enable = enabled;
        coverageEnabled.Enable = enabled;
        set(metricOptions, 'Enable', enabled);
        set([modelButton, openModelButton, openTestCaseButton, openCommonButton, buildButton, refreshExcelButton], 'Enable', enabled);
        openButton.Enable = enabled;
        menuButton.Enable = enabled;
        projectActionsEnabled = matlab.lang.OnOffSwitchState(~value && ~isempty(projectRoot));
        saveSettings.Enable = projectActionsEnabled;
        modelButton.Enable = projectActionsEnabled;
        openModelButton.Enable = projectActionsEnabled;
        buildButton.Enable = projectActionsEnabled;
        refreshExcelButton.Enable = projectActionsEnabled;
        saveProjectItem.Enable = projectActionsEnabled;
        closeProjectItem.Enable = projectActionsEnabled;
    end

    function file = savedHarnessFile()
        file = '';
        if ~isempty(projectRoot) && ~isempty(project.HarnessFile)
            candidate = fullfile(projectRoot, project.HarnessFile);
            if isfile(candidate)
                file = candidate;
                return
            end
        end
        if ~isempty(lastInfo) && isfile(lastInfo.HarnessFile)
            file = char(lastInfo.HarnessFile);
            return
        end
        if isempty(modelPath)
            return
        end
        [~, modelName] = fileparts(modelPath);
        folder = pwd;
        if ~isempty(projectRoot)
            folder = fullfile(projectRoot, 'input');
        end
        % Older project files may not store HarnessFile. Recover exactly
        % the expected harness, but never arbitrarily choose Harness_3.
        if ~isempty(project.HarnessName)
            candidate = fullfile(folder, [char(project.HarnessName) '.slx']);
        else
            candidate = fullfile(folder, [modelName '_Harness.slx']);
        end
        if isfile(candidate)
            file = candidate;
        end
    end

    function openHarnessForTestcase(testcaseName)
        % Activate the corresponding MAT dataset, not the first scenario.
        if busy, return; end
        try
            harnessFile = savedHarnessFile();
            if isempty(harnessFile) || ~isfile(harnessFile)
                error('BusHarnessApp:HarnessNotBuilt', ...
                    'Build Harness before opening a testcase for debugging.');
            end
            [harness, ~, ~, scenarios] = testHarnessScenarios(harnessFile);
            rows = testcaseList.Data;
            scenarioNames = harnessScenarioNames(rows.TestCase);
            match = find(rows.TestCase == string(testcaseName));
            if numel(match) ~= 1
                error('BusHarnessApp:DebugCase', ...
                    'Testcase "%s" is not uniquely present in the imported list.', ...
                    char(testcaseName));
            end
            scenario = scenarioNames(match);
            if ~ismember(scenario,scenarios)
                error('BusHarnessApp:DebugScenario', ...
                    ['Scenario "%s" is missing from the Signal Editor MAT. ' ...
                     'Reload Testcase or rebuild the Harness.'],char(scenario));
            end
            simState = string(get_param(harness,'SimulationStatus'));
            if ~ismember(lower(simState),["stopped","initialized","compiled"])
                error('BusHarnessApp:HarnessActive', ...
                    'Cannot change Signal Editor scenario while simulation is %s.', ...
                    char(simState));
            end
            editor = [char(harness) '/Signal Editor'];
            % ActiveScenario can be changed between Fast Restart runs.
            % Set it on the top-level harness, never the referenced model.
            set_param(editor,'ActiveScenario',char(scenario));
            if ~strcmp(string(get_param(editor,'ActiveScenario')),scenario)
                error('BusHarnessApp:ScenarioSelection', ...
                    'Signal Editor did not activate "%s".',char(scenario));
            end
            open_system(char(harness));
            observeFastRestart(false);
            open_system(editor);
            appendTestLog("Debug harness opened: " + string(testcaseName) + ...
                " | Signal Editor scenario: " + scenario);
        catch failure
            appendTestLog(buildFailureLines(failure, 'Could Not Open Testcase Harness'));
            uialert(app,failure.message,'Could Not Open Testcase Harness');
        end
    end

    function openHarness(~, ~)
        try
            file = savedHarnessFile();
            if isempty(file)
                [name, folder] = showFileDialog(@uigetfile, ...
                    {'*.slx;*.mdl', 'Simulink Models (*.slx, *.mdl)'}, 'Open Harness', harnessPickerFolder());
                if isequal(name, 0)
                    return
                end
                file = fullfile(folder, name);
            end
            open_system(file);
            observeFastRestart(false);
        catch failure
            appendLog(buildFailureLines(failure, 'Could Not Open Harness'));
            uialert(app, failure.message, 'Could Not Open Harness');
        end
    end

    function closeApp(~, ~)
        if ~busy && saveSelection()
            stopRunMonitor();
            delete(app);
        end
    end
end

function requireHarnessFunction(name, argumentCount)
resolved = which(name);
if isempty(resolved)
    error('BusHarnessApp:ToolMissing', '%s.m is not on the MATLAB path.', name);
end
count = nargin(name);
if count >= 0 && count < argumentCount
    error('BusHarnessApp:ToolVersionMismatch', ...
        ['MATLAB resolved %s to "%s". It accepts %d arguments, but this app passes %d. ' ...
         'Use the matching files from the same Simulink Testing release.'], ...
        name, resolved, count, argumentCount);
end
end

function info = buildSingleHarness(modelFile, excelPaths, inputFolder, checkCancel, selectedCases, publishMergedWorkbook)
%BUILDSINGLEHARNESS Keep only <Model>_Harness for the selected source model.
% Protect old .slx/.mdl and matching Signal Editor .mat files until the
% replacement was successfully generated. Do not touch unrelated models.
[~, modelName] = fileparts(char(modelFile));
base = [modelName '_Harness'];
files = [dir(fullfile(inputFolder, [base '*.slx'])); ...
         dir(fullfile(inputFolder, [base '*.mdl']))];
oldModels = strings(0,1);
for k = 1:numel(files)
    [~, stem] = fileparts(files(k).name);
    if strcmp(stem,base) || ~isempty(regexp(stem, ...
            ['^' regexptranslate('escape',base) '_[0-9]+$'],'once'))
        oldModels(end+1,1) = string(stem); %#ok<AGROW>
    end
end
% Include loaded stale harnesses even if the .slx was already deleted.
loaded = find_system('type','block_diagram');
for k = 1:numel(loaded)
    name = char(loaded{k});
    if strcmp(name,base) || ~isempty(regexp(name, ...
            ['^' regexptranslate('escape',base) '_[0-9]+$'],'once'))
        oldModels(end+1,1) = string(name); %#ok<AGROW>
    end
end
oldModels = unique(oldModels,'stable');
released = strings(0,1);
for k = 1:numel(oldModels)
    checkCancel();
    if prepareHarnessForBuild(char(oldModels(k)),inputFolder)
        released(end+1,1) = oldModels(k); %#ok<AGROW>
    end
end
% Collect only files belonging to generated harnesses, including orphan
% *_Inputs.mat files. Never delete a source model or unrelated project data.
filesToMove = strings(0,1);
for k = 1:numel(oldModels)
    stem = char(oldModels(k));
    for ext = {'.slx','.mdl','_Inputs.mat'}
        file = fullfile(inputFolder,[stem ext{1}]);
        if isfile(file)
            filesToMove(end+1,1) = string(file); %#ok<AGROW>
        end
    end
end
% Also clean up orphan numbered MATs whose SLX was manually deleted.
matFiles = dir(fullfile(inputFolder,[base '*_Inputs.mat']));
for k = 1:numel(matFiles)
    matName = matFiles(k).name;
    stem = extractBefore(string(matName),'_Inputs.mat');
    if stem == base || ~isempty(regexp(char(stem), ...
            ['^' regexptranslate('escape',base) '_[0-9]+$'],'once'))
        filesToMove(end+1,1) = string(fullfile(inputFolder,matName)); %#ok<AGROW>
    end
end
filesToMove = unique(filesToMove,'stable');
backupFolder = '';
moved = strings(0,1);
buildStarted = false;
try
    info = createBusTestHarness(modelFile,string(base),excelPaths,string(inputFolder),"","", ...
        checkCancel, selectedCases, @prepareReplacement);
    info.FastRestartDisabled = released;
catch failure
    % Remove any partial new model and MAT so the original can be restored.
    if buildStarted && bdIsLoaded(base)
        try
            close_system(base,0);
        catch cleanupError
            failure = addCause(failure,cleanupError);
        end
    end
    if buildStarted
        for ext = {'.slx','_Inputs.mat'}
            candidate = fullfile(inputFolder,[base ext{1}]);
            if isfile(candidate)
                try
                    delete(candidate);
                catch cleanupError
                    failure = addCause(failure,cleanupError);
                end
            end
        end
    end
    restorationErrors = strings(0,1);
    for k = 1:numel(moved)
        [~,n,e] = fileparts(char(moved(k)));
        [ok,msg] = movefile(fullfile(backupFolder,[n e]),char(moved(k)));
        if ~ok
            restorationErrors(end+1,1) = string(msg); %#ok<AGROW>
        end
    end
    if isempty(restorationErrors)
        if isfolder(backupFolder)
            try
                rmdir(backupFolder,'s');
            catch cleanupError
                failure = addCause(failure,cleanupError);
            end
        end
    else
        failure = addCause(failure,MException('BusHarness:Restore', ...
            'Could not restore an old harness. Backup remains in %s: %s', ...
            backupFolder,strjoin(restorationErrors,'; ')));
    end
    rethrow(failure);
end
% Delete backups only AFTER the new harness was saved successfully.
if isfolder(backupFolder)
    rmdir(backupFolder,'s');
end

    function prepareReplacement()
        publishMergedWorkbook();
        for oldName = reshape(oldModels,1,[])
            if bdIsLoaded(char(oldName))
                % Validation can run model callbacks. Recheck before discarding the old model.
                prepareHarnessForBuild(char(oldName),inputFolder);
                close_system(char(oldName),0);
            end
        end
        backupFolder = tempname(inputFolder);
        if ~mkdir(backupFolder)
            error('BusHarness:Backup','Unable to create temporary harness backup folder.');
        end
        for k = 1:numel(filesToMove)
            [~,n,e] = fileparts(char(filesToMove(k)));
            [ok,msg] = movefile(char(filesToMove(k)),fullfile(backupFolder,[n e]));
            if ~ok
                error('BusHarness:Backup','Cannot temporarily archive old harness: %s',msg);
            end
            moved(end+1,1) = filesToMove(k); %#ok<AGROW>
        end
        buildStarted = true;
    end
end

function disabled = prepareHarnessForBuild(name,inputFolder)
% Release an idle Fast Restart session before inspecting the referenced model.
% Run Test will reapply the user's preference to the replacement harness.
disabled = false;
if ~bdIsLoaded(name), return; end
file = get_param(name,'FileName');
if isempty(file) || ~strcmpi(fileparts(file),char(inputFolder))
    error('BusHarness:WrongHarness', ...
        'Loaded harness "%s" is outside "%s". Close it before Build Harness.',name,inputFolder);
end
status = get_param(name,'SimulationStatus');
if ~any(strcmpi(status,{'stopped','initialized','compiled'}))
    error('BusHarness:RunningHarness', ...
        'Harness "%s" is "%s". Finish the active simulation before Build Harness.',name,status);
end
if strcmpi(get_param(name,'FastRestart'),'on')
    set_param(name,'FastRestart','off');
    disabled = true;
end
status = get_param(name,'SimulationStatus');
if ~strcmpi(status,'stopped') || ~strcmpi(get_param(name,'FastRestart'),'off')
    error('BusHarness:RunningHarness', ...
        'Cannot rebuild "%s". SimulationStatus=%s, FastRestart=%s. Stop the simulation first.', ...
        name,status,get_param(name,'FastRestart'));
end
if strcmp(get_param(name,'Dirty'),'on')
    error('BusHarness:UnsavedHarness', ...
        'Harness "%s" has unsaved changes. Save or discard them before Build Harness.',name);
end
end

function [harness, model, active, scenarios] = testHarnessScenarios(file)
requireFile(file, [".slx", ".mdl"], 'harness');
[found, attributes] = fileattrib(file);
if ~found
    error('BusHarnessApp:TestHarness', 'Cannot resolve the harness path.');
end
file = attributes.Name;
[~, harness] = fileparts(file);
if bdIsLoaded(harness) && ~strcmpi(get_param(harness, 'FileName'), file)
    error('BusHarnessApp:TestHarness', 'Close the other loaded model named "%s" first.', harness);
end
load_system(file);
editor = [harness '/Signal Editor'];
cut = [harness '/Model Under Test'];
if getSimulinkBlockHandle(editor) < 0 || getSimulinkBlockHandle(cut) < 0
    error('BusHarnessApp:TestHarness', 'The harness requires Signal Editor and Model Under Test blocks.');
end
model = get_param(cut, 'ModelName');
active = get_param(editor, 'ActiveScenario');
matFile = get_param(editor, 'Filename');
if ~isfile(matFile)
    matFile = fullfile(fileparts(file), matFile);
end
requireFile(matFile, ".mat", 'Signal Editor data file');
variables = whos('-file', char(matFile));
datasets = strcmp({variables.class}, 'Simulink.SimulationData.Dataset');
scenarios = reshape(string({variables(datasets).name}), [], 1);
if isempty(scenarios) || ~any(scenarios == string(active))
    error('BusHarnessApp:TestScenarios', 'The Signal Editor has no valid active scenario.');
end
end

function code = verificationCode(choice)
% Mode 1 retains compatibility with existing interval-based harnesses.
switch choice
    case 'Whole time group'
        code = 1;
    case 'Checkpoint only'
        code = 2;
    otherwise
        error('BusHarnessApp:VerificationMode','Invalid Integration verify selection.');
end
end

function yes = inputOnlyAssessment(harness)
assessment = getSimulinkBlockHandle([harness '/Test Assessment']);
yes = assessment >= 0 && strcmp(get_param(assessment,'Tag'),'BusHarnessInputOnly');
end

function configureVerification(harness,choice)
if inputOnlyAssessment(harness), return; end
code = verificationCode(choice);
block = getSimulinkBlockHandle([harness '/Verification Mode']);
if block < 0
    error('BusHarnessApp:VerificationMode','Use Load Testcase to Harness to enable Integration verify.');
end
if code == 2 && ~strcmp(get_param(block,'Tag'),'BusHarnessCheckpointV1')
    error('BusHarnessApp:CheckpointHarness', ...
        'Use Load Testcase to Harness once to update Test Assessment for Checkpoint only.');
end
if str2double(get_param(block,'Value')) ~= code
    set_param(block,'Value',num2str(code));
end
end

function addScenarioTestCase(suite, name, harness, active, scenarios, checkCancel)
tc = createTestCase(suite, 'simulation', name);
setProperty(tc, 'Model', harness, 'SimulationMode', 'Normal', ...
    'UseSignalEditorScenarios', true, 'SignalEditorScenario', char(active));
for k = 1:numel(scenarios)
    checkCancel();
    scenario = char(scenarios(k));
    iteration = sltestiteration;
    setTestParam(iteration, 'SignalEditorScenario', scenario);
    addIteration(tc, iteration, scenario);
end
end

function enableIterations(iterations, enabled)
for k = 1:numel(iterations)
    iterations(k).Enabled = enabled(k);
end
end

function data = emptyTestcaseTable()
data = table(false(0, 1), strings(0, 1), 'VariableNames', {'Selected', 'TestCase'});
end

function cells = filterWorkbookCases(cells, cases, chosen)
% Retain header and only complete testcase blocks, preserving original rows.
keep = false(size(cells,1),1);
keep(1) = true;
for k = find(chosen(:).')
    keep(cases(k).FirstRow:cases(k).LastRow) = true;
end
cells = cells(keep,:);
end

function file = writeMergedWorkbook(workbooks, selectedNames, folder, sourceFiles, checkCancel)
%WRITEMERGEDWORKBOOK One fixed multi-sheet Excel file per project.
% Never append numeric suffixes on successive Build/Reload operations.
file = fullfile(folder, 'Testcases_Merged.xlsx');
if any(strcmpi(string(sourceFiles(:)), string(file)))
    error('BusHarnessApp:MergedWorkbook', ...
        'Do not add the generated Testcases_Merged.xlsx as a testcase source.');
end
staged = [tempname(folder) '.xlsx'];
cleanup = onCleanup(@() removeTemp(staged)); %#ok<NASGU>
writtenSheets = 0;
for k = 1:numel(workbooks)
    checkCancel();
    group = workbooks(k);
    if isempty(group.Cases)
        continue
    end
    chosen = ismember(string({group.Cases.Name}), selectedNames);
    if ~any(chosen)
        continue
    end
    cells = filterWorkbookCases(group.Cells, group.Cases, chosen);
    % The prefix is stable and unique even when source sheets have the same
    % name, contain invalid Excel characters or exceed 31 characters.
    cleanName = regexprep(char(group.Sheet), '[^a-zA-Z0-9_-]', '_');
    cleanName = cleanName(1:min(numel(cleanName), 25));
    if isempty(cleanName)
        cleanName = 'Sheet';
    end
    sheetName = sprintf('S%03d_%s', k, cleanName);
    % readcell represents empty spreadsheet cells as missing values.
    blank = cellfun(@(value) isempty(value) || ...
        (isscalar(value) && ismissing(value)), cells);
    cells(blank) = {''};
    try
        writecell(cells, staged, 'Sheet', sheetName, 'Range', 'A1');
    catch failure
        throw(addCause(MException('BusHarnessApp:MergedWorkbook', ...
            'Could not write source sheet "%s" into merged workbook: %s', ...
            char(group.Sheet), failure.message),failure));
    end
    writtenSheets = writtenSheets + 1;
end
if writtenSheets == 0
    error('BusHarnessApp:MergedWorkbook', ...
        'No selected testcase sheet is available for merge.');
end
checkCancel();
% Replace only once all worksheets have been written successfully.
[ok, message] = movefile(staged, file, 'f');
if ~ok
    error('BusHarnessApp:MergedWorkbook', ...
        'Cannot replace the merged workbook "%s". Close it in Excel and retry. %s', ...
        file, message);
end
end

function removeLegacyMergedWorkbooks(workbooks, folder, currentFile)
% Remove only known legacy generated names of these exact source sheets.
% Never delete arbitrary Excel files in the project Input directory.
for k = 1:numel(workbooks)
    [~, sourceName] = fileparts(char(workbooks(k).Source));
    sheetName = regexprep(char(workbooks(k).Sheet), '[^a-zA-Z0-9_-]', '_');
    prefix = [sourceName '_' sheetName '_Merged'];
    files = dir(fullfile(folder, [prefix '*.xlsx']));
    for j = 1:numel(files)
        candidate = files(j).name;
        if files(j).isdir || ~isempty(regexpi(candidate, '^~\$', 'once'))
            continue
        end
        if isempty(regexp(candidate, ['^' regexptranslate('escape',prefix) ...
                '(?:_[0-9]+)?\.xlsx$'], 'once'))
            continue
        end
        oldFile = fullfile(folder, candidate);
        if strcmpi(oldFile, currentFile)
            continue
        end
        try
            delete(oldFile);
        catch failure
            warning('BusHarnessApp:MergeCleanup', ...
                'Could not remove old generated merge file "%s": %s', ...
                oldFile, failure.message);
        end
    end
end
end

function requireFile(file, extensions, label)
[~, ~, extension] = fileparts(file);
if ~isfile(file) || ~any(strcmpi(extension, extensions))
    error('BusHarnessApp:InvalidFile', 'Select a valid %s file.', label);
end
end

function data = emptyProject()
data = struct('SchemaVersion', 2, 'ModelFile', '', 'TestCaseFiles', {{}}, 'CommonFiles', {{}}, ...
    'HarnessName', '', 'HarnessFile', '', 'ScenarioFile', '', 'TestManagerFile', '', 'ToolVersion', '');
end

function data = readProject(file)
data = jsondecode(fileread(file));
template = emptyProject();
if isstruct(data) && isscalar(data) && isfield(data, 'SchemaVersion') && ...
        isequal(data.SchemaVersion, 1) && isfield(data, 'TestCaseFile') && ischar(data.TestCaseFile)
    legacy = data.TestCaseFile;
    data = rmfield(data, 'TestCaseFile');
    data.SchemaVersion = 2;
    data.TestCaseFiles = {};
    if ~isempty(legacy)
        data.TestCaseFiles = {legacy};
    end
end
if isstruct(data) && isscalar(data) && ~isfield(data, 'CommonFiles')
    data.CommonFiles = {};
end
if isstruct(data) && isscalar(data) && ~isfield(data, 'TestManagerFile')
    data.TestManagerFile = '';
end
if ~isstruct(data) || ~isscalar(data) || ...
        ~all(isfield(data, fieldnames(template))) || ~isequal(data.SchemaVersion, 2)
    error('BusHarnessApp:ProjectFormat', 'Unsupported Simulink Testing project format.');
end
fields = setdiff(fieldnames(template), {'SchemaVersion','TestCaseFiles','CommonFiles'});
for k = 1:numel(fields)
    value = data.(fields{k});
    if ~ischar(value) || (~isempty(value) && ~isrow(value))
        error('BusHarnessApp:ProjectFormat', 'Invalid project field: %s.', fields{k});
    end
end
if isempty(data.TestCaseFiles)
    data.TestCaseFiles = {};
elseif ~iscellstr(data.TestCaseFiles)
    error('BusHarnessApp:ProjectFormat', 'TestCaseFiles must contain Excel paths.');
end
data.TestCaseFiles = reshape(data.TestCaseFiles, 1, []);
for k = 1:numel(data.TestCaseFiles)
    value = data.TestCaseFiles{k};
    if ~isAbsolutePath(value) && (isempty(regexp(value, '^((input|testcases)/)[^/\\:]+$', 'once')) || ...
            any(endsWith(value, {'/.','/..'})))
        error('BusHarnessApp:ProjectFormat', 'Invalid testcase path: %s.', value);
    end
end
if isempty(data.CommonFiles)
    data.CommonFiles = {};
elseif ~iscellstr(data.CommonFiles) || ~all(cellfun(@isAbsolutePath, data.CommonFiles(:)))
    error('BusHarnessApp:ProjectFormat', 'CommonFiles must contain absolute Excel paths.');
end
data.CommonFiles = reshape(data.CommonFiles, 1, []);
paths = {'HarnessFile','ScenarioFile','TestManagerFile'};
prefixes = {'(input|harness)','(input|harness)','output'};
for k = 1:numel(paths)
    value = data.(paths{k});
    pattern = ['^' prefixes{k} '/[^/\\:]+$'];
    if ~isempty(value) && (isempty(regexp(value, pattern, 'once')) || ...
            any(endsWith(value, {'/.','/..'})))
        error('BusHarnessApp:ProjectFormat', 'Invalid project-relative path: %s.', value);
    end
end
end

function files = projectFiles(root)
files = dir(root);
files = files(~[files.isdir] & endsWith({files.name}, '.prj', 'IgnoreCase', true));
end

function writeProject(destination, data)
folder = fileparts(destination);
if ~isfolder(folder)
    parent = fileparts(folder);
    if isempty(parent) || ~isfolder(parent)
        error('BusHarnessApp:ProjectFolder', ...
            'The project location is unavailable. Check that the drive or network folder is connected.');
    end
    makeFolder(folder);
end
temp = [tempname(folder) '.tmp'];
cleanup = onCleanup(@() removeTemp(temp)); %#ok<NASGU>
[file, message] = fopen(temp, 'w', 'n', 'UTF-8');
if file == -1
    error('BusHarnessApp:ProjectWrite', '%s', message);
end
closeFile = onCleanup(@() fclose(file));
fprintf(file, '%s\n', jsonencode(data));
[message, code] = ferror(file);
if code ~= 0
    error('BusHarnessApp:ProjectWrite', 'Could not write the temporary project file: %s', message);
end
clear closeFile
[ok, message] = movefile(temp, destination, 'f');
if ~ok
    error('BusHarnessApp:ProjectWrite', '%s', message);
end
end

function removeTemp(file)
if isfile(file)
    delete(file);
end
end

function makeFolder(folder)
[ok, message] = mkdir(folder);
if ~ok
    error('BusHarnessApp:ProjectFolder', '%s', message);
end
end

function file = testcasePath(root, storedPath)
file = storedPath;
if ~isempty(file) && ~isAbsolutePath(file)
    file = fullfile(root, file);
end
end

function result = isAbsolutePath(file)
result = ~isempty(regexp(file, '^(?:[A-Za-z]:[\\/]|/|\\\\)', 'once'));
end

function label = fileLabel(path)
[~, stem, extension] = fileparts(path);
label = [stem extension];
end

function sample = modelSampleTime(harness)
% Read the exact fundamental step used by the harness, in seconds.
% For legacy harnesses with FixedStep=auto, fall back to the referenced
% model without inventing a step. New harnesses always store numeric step.
sample = NaN;
try
    [~,name] = fileparts(char(harness));
    if isfile(harness), load_system(char(harness)); end
    if ~bdIsLoaded(name), return; end
    if ~strcmp(get_param(name,'SolverType'),'Fixed-step'), return; end
    value = get_param(name,'FixedStep');
    step = str2double(value);
    if isfinite(step) && step > 0
        sample = step;
        return
    end
    modelBlock = find_system(name,'SearchDepth',1,'BlockType','ModelReference');
    if ~isempty(modelBlock)
        source = string(get_param(modelBlock{1},'ModelName'));
        sample = resolveHarnessSampleTime(source);
    end
catch
    % Unknown step means the viewer must not use a fabricated sample time.
end
end

function [records, captureErrors] = collectDataResults(results, selected, integration, harness)
captureErrors = strings(0,1);
% Keep explicit per-iteration logging diagnostics. Never silently turn a
% missing Model signal into a valid zero-valued waveform.
records = struct('Name',{},'Status',{},'OutputStatus',{},'Signals',{},'Diagnostic',{});
for k=1:numel(results)
    iterations = getIterationResults(results(k));
    for j=1:numel(iterations)
        item = iterations(j);
        if ~any(string(item.Name) == string(selected)), continue; end
        signals = struct('Name',{},'Time',{},'Data',{});
        diagnostics = strings(0,1);
        try
            runs = getOutputRuns(item);
            if isempty(runs)
                diagnostics(end+1) = "getOutputRuns returned no simulation runs. " + ...
                    "Check logging of Model Under Test output lines.";
            end
            for r=1:numel(runs)
                try
                    [captured,runDiagnostic,runErrors] = collectSdiModelSignals(runs(r), [char(harness) '/Model Under Test']);
                    if ~isempty(runErrors)
                        captureErrors = [captureErrors; "SDI [" + string(item.Name) + ...
                            "], run " + string(r); runErrors]; %#ok<AGROW>
                    end
                    signals = [signals;captured]; %#ok<AGROW>
                    if strlength(string(runDiagnostic))>0
                        diagnostics(end+1) = string(runDiagnostic); %#ok<AGROW>
                    end
                catch signalError
                    captureErrors = [captureErrors; string(buildFailureLines(signalError, ...
                        "SDI [" + string(item.Name) + "], run " + string(r)))]; %#ok<AGROW>
                    diagnostics(end+1) = string(signalError.message); %#ok<AGROW>
                end
            end
        catch outputError
            captureErrors = [captureErrors; string(buildFailureLines(outputError, ...
                "Cannot obtain Test Manager output runs [" + string(item.Name) + "]"))]; %#ok<AGROW>
            diagnostics(end+1) = string(outputError.message);
        end
        if isempty(signals)
            diagnostics(end+1) = "No recorded Model output signals. " + ...
                "Run Test again with output logging enabled.";
        else
            captured = reshape(string({signals.Name}),1,[]);
            diagnostics(end+1) = "Logged Model signals: " + strjoin(captured,', ');
        end
        outputStatus = "Unknown";
        if integration
            try
                outputStatus = integrationOutputStatus(item, [char(harness) '/Test Assessment']);
            catch issue
                captureErrors = [captureErrors; string(buildFailureLines(issue, ...
                    "Output verification [" + string(item.Name) + "]"))]; %#ok<AGROW>
            end
        end
        records(end+1,1) = struct('Name',char(string(item.Name)), ...
            'Status',char(iterationStatusForData(item.Outcome)), 'OutputStatus',char(outputStatus), ...
            'Signals',signals, ...
            'Diagnostic',char(strjoin(diagnostics,' | '))); %#ok<AGROW>
    end
end
end

function label = iterationStatusForData(value)
if isnumeric(value)
    names = ["Disabled","Incomplete","Passed","Failed"];
    idx = double(value)+1;
    if idx>=1 && idx<=4, label=names(idx); else, label="Unknown"; end
else
    label=string(value);
end
end

function loggingIssue = enableHarnessOutputLogging(harness)
loggingIssue = [];
% Enable logging of Model Under Test output lines, not assessment expects.
[~,name] = fileparts(char(harness));
if isfile(harness), load_system(char(harness)); end
block = [name '/Model Under Test'];
ports = get_param(block,'PortHandles');
if ~strcmpi(get_param(name,'SignalLogging'),'on')
    if isa(getActiveConfigSet(name),'Simulink.ConfigSetRef')
        try
            if configset.reference.isParameterOverridden(name,'SignalLogging')
                set_param(name,'SignalLogging','on');
            else
                configset.reference.overrideParameter(name,'SignalLogging','on');
            end
        catch issue
            % Still mark output lines for the Test Manager logging request.
            loggingIssue = issue;
        end
    else
        set_param(name,'SignalLogging','on');
    end
end
for k=1:numel(ports.Outport)
    lineHandle = get_param(ports.Outport(k),'Line');
    if lineHandle > 0
        set_param(ports.Outport(k),'DataLogging','on');
    end
end
save_system(name);
end

function configureOutputLoggingForTest(tc,harness)
% Record model output ports in Test Manager Simulation Outputs. Avoid
% duplicate LoggedSignalSet objects on subsequent Run Test clicks.
[~,name] = fileparts(char(harness));
block = [name '/Model Under Test'];
ports = get_param(block,'PortHandles');
if isempty(ports.Outport), return; end
try
    sets = getLoggedSignalSets(tc);
catch
    sets = [];
end
setName = 'DataViewer_ModelOutputs';
chosen = [];
for j=1:numel(sets)
    try
        if strcmp(char(string(sets(j).Name)),setName)
            chosen = sets(j); break
        end
    catch
    end
end
if isempty(chosen)
    chosen = addLoggedSignalSet(tc,'Name',setName);
end
try
    old = getLoggedSignals(chosen);
catch
    old = [];
end
for k=1:numel(ports.Outport)
    exists = false;
    for q=1:numel(old)
        try
            pathText = char(string(old(q).BlockPath));
            if contains(pathText,block) && double(old(q).PortIndex)==k
                exists=true; break
            end
        catch
        end
    end
    if ~exists
        addLoggedSignal(chosen,block,k);
    end
end
end

function [name, previous] = setHarnessFastRestart(file, enabled)
%SETHARNESSFASTRESTART Set Fast Restart on the harness top-level model.
if ~isfile(file)
    error('BusHarnessApp:FastRestartHarness', 'Harness file does not exist. Build Harness first.');
end
[~, name] = fileparts(char(file));
if bdIsLoaded(name)
    loadedFile = get_param(name, 'FileName');
    if ~strcmpi(char(string(loadedFile)), char(string(file)))
        error('BusHarnessApp:FastRestartHarness', ...
            'Another model named "%s" is loaded. Close that model first.', name);
    end
else
    load_system(file);
end
previous = strcmpi(get_param(name, 'FastRestart'), 'on');
requested = fastRestartText(enabled);
if previous ~= logical(enabled)
    set_param(name, 'FastRestart', requested);
end
end

function value = fastRestartText(enabled)
if enabled
    value = 'on';
else
    value = 'off';
end
end

function verifyHarnessMatBeforeRun(harnessFile, selected, integration)
%VERIFYHARNESSMATBEFORERUN Guard against stale MAT link or missing scenarios.
if ~isfile(harnessFile)
    error('BusHarnessApp:MissingHarness', 'Harness file is missing.');
end
[folder, harness] = fileparts(char(harnessFile));
load_system(char(harnessFile));
editor = [harness '/Signal Editor'];
linked = string(get_param(editor, 'Filename'));
if ~isfile(linked)
    linked = string(fullfile(folder, char(linked)));
end
if ~isfile(linked)
    error('BusHarnessApp:MissingScenarioMAT', ...
        'Signal Editor MAT file is not accessible. Use Load Testcase to Harness.');
end
variables = whos('-file', char(linked));
matNames = string({variables(strcmp({variables.class}, ...
    'Simulink.SimulationData.Dataset')).name});
missing = reshape(string(selected),[],1);
missing = missing(~ismember(missing,matNames));
if ~isempty(missing)
    error('BusHarnessApp:MissingScenario', ...
        'Selected scenario(s) missing in current Signal Editor MAT: %s. Reload or Build Test.', ...
        strjoin(cellstr(missing),', '));
end
if integration && ~inputOnlyAssessment(harness)
    step = str2double(get_param(harness,'FixedStep'));
    if getSimulinkBlockHandle([harness '/Verification Mode']) < 0
        error('BusHarnessApp:VerificationMode','Use Load Testcase to Harness to enable Integration verify.');
    end
    period = get_param([harness '/Verification Mode'],'UserData');
    if ~isfinite(step) || step <= 0 || ~isscalar(period) || ~isfinite(period) || period <= 0
        error('BusHarnessApp:IntegrationSampleTime', ...
            'Integration verify requires valid harness and assessment sample times. Use Build Harness.');
    end
    tolerance = min(step,period)*1e-6;
    for name = reshape(string(selected),1,[])
        stored = load(char(linked),char(name));
        [~, events] = outputComparisonSignals(stored.(char(name)));
        if isempty(events) || ~all([events.IsWindow])
            error('BusHarnessApp:IntegrationHarness', ...
                'Use Load Testcase to Harness to enable Integration verify.');
        end
        for event = events
            times = double(event.Track.Time(:));
            levels = event.Track.Data(:);
            if isfield(event.Track.UserData,'CheckpointEncoding')
                points = times(levels == 2);
            elseif integration == 2
                error('BusHarnessApp:CheckpointData','Use Load Testcase to Harness to update checkpoint data for "%s".',char(name));
            else
                points = times(levels > 0);
            end
            offGrid = find(abs(points - round(points/step)*step) > tolerance | ...
                abs(points - round(points/period)*period) > tolerance,1);
            if ~isempty(offGrid)
                error('BusHarnessApp:IntegrationSampleTime', ...
                    ['Testcase "%s", %s.%s: output verification start %.15g ms is off the sample grid ' ...
                     '(harness %.15g ms, assessment %.15g ms).'], ...
                    char(name), char(event.Bus), char(event.Signal), ...
                    1000*points(offGrid),1000*step,1000*period);
            end
        end
    end
end
end
