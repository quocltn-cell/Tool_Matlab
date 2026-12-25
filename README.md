# Simulink Testing v2.4.1

## Workspace

During Run Selected, the ⋯ menu and right-click still offer View Signals and View Report after run. The latest requested report opens when the batch finishes. MATLAB may delay clicks while Test Manager is executing synchronously. Selection, editing and launching another run stay locked. The full menu returns when the run ends.

While the tool is idle, switching Fast Restart on or off in the current harness updates the Settings checkbox within the next polling cycle (normally 0.5 seconds). Run Test applies this value to Test Manager. Save Project stores it. Temporary changes made by Build Harness leave the run preference intact.

Open **…** to create, open, save or close a project. Select the Simulink model and workbooks. **Build Harness** imports all validated cases from those workbooks. The checkboxes in Test Explorer only determine which cases to run. Settings take effect immediately. Save stores simulation mode, tolerance, verification mode, Fast Restart and coverage options in the project. Existing projects without these options use the defaults.

Use **Build Harness** and **Build Test** to prepare a new project. **Update Testcases** refreshes existing MAT scenarios. Use **Load Testcase to Harness** for structural changes. **Show Execution Log** opens one full-width, scrollable log. The most recently updated section appears first. Harness and test errors stay separate in exported TXT files. Drag the vertical divider to resize Explorer and Viewer. Drag the horizontal dividers to adjust the log area and the Signals panel. Hiding and reopening panes keeps these proportions for the session.

Right-click a testcase or open its ⋯ menu and choose **View Signals** to reveal Input and Output. Clicking names only highlights rows. **View Report** leaves the current plots unchanged. After a new run, use **View Signals** to inspect the results. Checkboxes control **Run Selected** independently. A workbook or sheet checkbox selects or clears all imported cases in that group, even when collapsed or filtered. A dash indicates a partial selection. Click the first testcase name, Shift-click the last, then tick or untick one checkbox in the highlighted range. Only visible cases in the range change. Shift-clicking a second checkbox also works. Right-click a case to view signals, view its latest run summary, run or update the case, open its harness, run or update the sheet, or update its workbook. Sheet and workbook commands include all imported cases in that group, including hidden rows. Updates validate the selected scenarios before one MAT update. **Generate Report** exports the latest Test Manager run.

Select Input and Output signals in the lower left. Stacked plots share a vertical cursor, horizontal zoom and one time ruler fixed below the scrolling rows. Hover over a short name to see its full signal path. The red **×** at the lower left of each row deselects that signal and **Clear View** clears both plot selections. **Hide Explorer** expands the plots. The viewer shows the latest batch. Tree badges retain the last known verdict per case until invalidated.

## v2.4.1 — Keep testcase inspection available during full runs and restore all actions on completion

- Release type: **PATCH**.

## v2.4.0 — Combine harness and test messages in one full-width Execution Log and fix keyboard shortcuts in the single-screen viewer

- Release type: **MINOR**.

## v2.3.0 — Mirror Fast Restart changes from the open harness in Test Settings

- Release type: **MINOR**.

## v2.2.3 — Disable idle Fast Restart before Build Harness and keep the saved Run Test preference

- Release type: **PATCH**.

## v2.2.2 — Center a larger red SVG remove icon in each waveform row

- Release type: **PATCH**.

## v2.2.1 — Keep Build Log and Run Log side by side at full height when resizing

- Release type: **PATCH**.

## v2.2.0 — Show Input and Output only through View Signals and add draggable workspace and log dividers

- Release type: **MINOR**.

## v2.1.0 — Stack compact waveforms with a fixed time ruler, aligned cursor and small red remove controls

- Release type: **MINOR**.

## v2.0.0 — Build all Excel cases, select visible ranges with Shift and retire Off from Integration verify

- Release type: **MAJOR**.

## v1.22.0 — Select imported testcases by workbook and sheet in Test Explorer

- Release type: **MINOR**.

## v1.21.0 — Combine Test Explorer, Signals and Test Viewer in one workspace with project settings and scoped actions

- Release type: **MINOR**.

## Imported Test Cases

Run Test groups imported cases by Excel workbook and worksheet. Keep runCaseTree.html beside BusHarnessApp.m. Search filters case names without changing checked cases. Select All applies to the entire imported list, including hidden rows. Run Test runs all checked cases together.

Right-click a testcase or use its ⋯ button to run just that row, update its existing MAT scenario from the source worksheet, or open the harness with that scenario active. A single run leaves the batch selection intact. The badges show each iteration’s most recent overall result in the current project session. Report and Data results correspond to the latest run.

Updating a single case clears its badge and invalidates the previous run report and plots. It preserves other MAT scenarios and the merged workbook. Use Load Testcase to Harness for interface changes. As with Reload Testcase, a compiled Signal Editor may need to exit Fast Restart to pick up changes.

## v1.20.0 — Show inputs and outputs together in Data with a shared testcase, cursor and zoom

- Release type: **MINOR**.

## v1.19.2 — Use scalable rounded-square SVG add and remove icons for Test Case and Test Common workbooks.

- Release type: **PATCH**.

## v1.19.1 — Filter the Output Signals table while typing and preserve hidden selections, row colors and plotted waveforms.

- Release type: **PATCH**.

## v1.19.0 — Group imported testcases by workbook and sheet with search, iteration verdicts, and per-case run, update and open actions.

- Release type: **MINOR**.

## Run Test and Integration verify

Choose **… → Test Settings → Integration verify**. Build Test creates one Test Manager case with the selected scenario iterations. Projects previously saved with Off now use Checkpoint only. Review this change before comparing results with older runs. You can change verification between runs.

| Choice | When the tool checks each output |
|---|---|
| Checkpoint only (default) | One sample at each Type O timestamp for that signal. |
| Whole time group | From a Type O row up to but excluding the next positive Excel time change, including changes on input-only and time-only rows. |

Excel times are cumulative delays in milliseconds. A final Type O row checks the last sample. In the Data output plots a pale green band marks each active verification interval for the selected signal. The band indicates timing regardless of the verdict.

For an existing project, run **Load Testcase to Harness** once to update the assessment and event tracks, then **Build Test** to replace the old two-case file. Reload Testcase alone updates MAT data and cannot install the new assessment.

For unsigned integer inputs and expected outputs, the tool floors floating-point literals, parameter values and formula samples before checking the destination range and assigning the signal datatype. Both 16.4 and 16.9 become 16. Negative values and 256 for uint8 still fail validation.

## v1.18.0 — Unify Run Test settings, show per-output verification intervals, and floor floating-point values for unsigned integer signals.

- Release type: **MINOR**.

## v1.17.1 — Use model-local coverage overrides for configuration references and log actual settings when Test Manager must handle coverage.

- Release type: **PATCH**.

## v1.17.0 — Support the same plain and min/max time formulas for Type I inputs and Type O expected outputs.

- Release type: **MINOR**.

## v1.16.0 — Support min and max bounds on CurrentTime and EnableTime ramps for scalar Type O expected values during build and reload.

- Release type: **MINOR**.

## v1.15.2 — Include Model Under Test in harness coverage and synchronize its in-memory coverage switch without saving the source model.

- Release type: **PATCH**.

## v1.15.1 — Synchronize Enable Coverage with the harness on toggle, harness generation, Build Test and Run Test. Verify and log the applied state.

- Release type: **PATCH**.

## v1.15.0 — Set absolute tolerance for floating-point output equality in Run Test settings and Test Assessment.

- Release type: **MINOR**.

## v1.14.6 — Capture model output ports directly and resolve referenced output sources and uniquely paired bus leaves.

- Release type: **PATCH**.

## v1.14.5 — Scope recorded waveforms to the Model Under Test block, match qualified bus paths, and preserve timetable simulation timestamps.

- Release type: **PATCH**.

## v1.14.4 — Read cursor values from the plotted staircase samples at output transitions.

- Release type: **PATCH**.

## v1.14.3 — Keep equal output waveforms green after the verification window closes.

- Release type: **PATCH**.

## v1.14.2 — Keep matching output steps green across transitions, final samples and long recordings.

- Release type: **PATCH**.

## v1.14.1 — Open output waveforms by signal name or Plot checkbox and match already-qualified Excel output paths.

- Release type: **PATCH**.

## v1.14.0 — Update testcase interfaces in the existing harness while preserving custom blocks and connected signals.

- Release type: **MINOR**.

## v1.13.3 — Show the Integration output verification verdict for each iteration alongside its overall Test Manager outcome.

- Release type: **PATCH**.

## v1.13.2 — Use timestamp-only ErrorLog filenames for saved operation errors.

- Release type: **PATCH**.

## v1.13.1 — Copy the source model fixed-point net slope setting into generated harnesses.

- Release type: **PATCH**.

## v1.13.0 — Keep the Simulink Testing window on top by default, with a toggle in the header.

- Release type: **MINOR**.

## v1.12.0 — Save detailed Build Harness, Load Testcase to Harness, and Reload Testcase errors in the project output folder.

On failure, the Setting tab shows the operation stage, exception details, and available Simulink diagnostics. Each failure creates a UTF-8 text file in `output` with the naming format `ErrorLog_yyyyMMdd_HHmmss_SSS.txt`. The Build Log displays the saved path.

- Release type: **MINOR**.

## v1.11.0 — Capture Run Test failures from Simulink diagnostics and save failed runs as UTF-8 text logs.

If **Run Test** stops with an exception or completes with failed, incomplete, or unknown results, the Run Log displays the available diagnostic details. The app creates a separate UTF-8 `ErrorLog_*.txt` file in the project's `output` folder and displays its path in the Run Log.

- Release type: **MINOR**.

## v1.10.4 — Include full exception causes and Test Manager diagnostics in operation logs.

- Release type: **PATCH**.

## v1.10.3 — Validate Excel and model-dependent testcase values before generating or replacing the harness.

- Release type: **PATCH**.

## v1.10.2 — Keep Build Log diagnostics column-shaped so they can display the original build error.

- Release type: **PATCH**.

## v1.10.0 — Unit Test and Integration Test

In **Run Test → Unit Test**, expected output checks remain active from their first Type O row and use the latest expectation for that signal. In **Run Test → Integration Test**, each Type O row checks that signal only at the specified simulation sample. For example, output checkpoints at an accumulated 100 ms and 300 ms evaluate once at each of those times. Match the accumulated Excel times to the model sample grid.

For an existing project, use **Build Harness** and **Build Test** once to add Integration Test support. Both tabs share the harness, testcase selection and run settings. In **Data → Output**, Integration Test colors and markers represent the checkpoint samples.

## v1.9.2 — Fix feedback metadata storage

Build Harness saves the feedback input names on the Model Under Test block. Reload Testcase reads those names from the same block.

## v1.9.6 — Speed up Data viewer waveform drawing and comparison.

- Release type: **PATCH**.

## v1.9.5 — Verify only outputs specified by the active testcase scenario.

- Release type: **PATCH**.

## v1.9.3 — Show nested MATLAB and Simulink error causes in build logs.

- Release type: **PATCH**.

## v1.9.0 — Harness output feedback

When a model has output `Output` and input `Output_inp`, Build Harness connects the output to the input through a Unit Delay with inherited sample time and initial value zero. It matches the actual model port names, including bus ports. The feedback input has no Signal Editor stimulus and its Excel input rows are ignored. Inputs without a matching output and function-call inputs follow their standard wiring.

## v1.9.1 — Restore optional Excel cancellation defaults and diagnose mismatched harness functions.

- Release type: **PATCH**.

## v1.8.0 — Expected output comparisons

In Excel rows with `Type = O`, use `> 30`, `< Limit` or `!= 42` in `Value`. A plain value still means equality. The operator and threshold take effect at the row's accumulated time, then hold until the next output row for that signal. Another signal's row does not change the comparison. If a signal uses these operators, its comparison starts at that signal's first output row in each testcase.

A parameter name is resolved in the MATLAB Base Workspace when building or reloading. The threshold uses the output signal's datatype and value validation. For array outputs, greater/less compares all elements and inequality requires at least one different element.

Use **Load Testcase to Harness** or **Build Harness** the first time a signal gains a comparison input. Afterward, **Reload Testcase** can change its operator, threshold and timing through the existing MAT interface.

## v1.7.0 — Build elapsed time and Cancel

- **Setting** shows build time in `HH:MM:SS`. Cancel stops Build Harness, Load Testcase to Harness or Reload Testcase at the next safe checkpoint.
- **Run Test** provides Cancel for Build Test and Run Test. The report dialog can also cancel export before the new report replaces an existing file.
- During a test run, the app requests a stop on the active harness simulation. MATLAB may defer the callback during a synchronous compile, simulation or report export. If the batch is cancelled, the app skips publishing its results.

## v1.6.2 — Restore batch Run Test and single combined report

- **PATCH:** Revert per-case Test Manager execution to one `run(tc)` for all ticked iterations. PASS/FAIL results appear together after Test Manager finishes, as requested.
- Restore one `ResultSet` and one **Gen Report** for all selected testcases, not separate report files.
- Preserve bold outcome lines in the same scrollable Run Log, Fast Restart configuration, Elapsed clock, progress footer, debug Open Harness, and model hierarchy diagnostics.
- Display `Testcase Running: All selected` while the batch runs and `Completed` afterward. The progress bar does not invent intermediate percentages while the synchronous run executes.
- Runtime validation still requires MATLAB/Simulink.

## v1.6.1 — Fix incompatible-size error in Fast Restart log

- **PATCH:** Correct invalid MATLAB char-vector addition in the Fast Restart multi-testcase Run Log. Use bracket concatenation instead of `+` for two character literals.
- No change to testcase execution, Fast Restart configuration, Data Output, reports or rich Run Log.
- Added regression guard; MATLAB/Simulink runtime confirmation still needed.

## v1.6.0 — Live testcase progress in the original Run Log

- **MINOR:** Removed the separate Testcase results panel. A bold **Testcase Running: <name>** label now shows which case is executing; **<name>: Passed/Failed** is added in bold green/red directly in the same scrollable Run Log immediately after each iteration finishes.
- The Simulink Test Manager `run(tc)` API is synchronous. Each selected iteration is run separately so its outcome can be displayed before the next case starts. Fast Restart **compile reuse across independent runs is not guaranteed** and may incur overhead.
- Results from all case runs are retained for Data Output. Generate Report writes one file per completed run when several iterations were selected.
- Preserves model hierarchy, status, HH:MM:SS clock and progress footer. Interactive MATLAB/Simulink verification remains necessary.

## v1.5.2 — Quiet Run Log and bold testcase outcomes

- **PATCH** — Suppress repetitive `Model status: compiled/restarting/running` lines from Run Log while keeping status updates and compile tracking active.
- Add a compact, scrollable **Testcase results** area above the Run Log. Both testcase names and PASS/FAIL outcomes are **bold**; PASS appears green and FAIL red.
- Remove the redundant end-of-run `Compiled model count: not reported ...` and `Hierarchy contains ...` lines; model hierarchy information remains available in the initial diagnostics and run monitor header.
- Retain the complete plain-text Run Log for diagnostics, Test Manager outcomes, model hierarchy, per-iteration duration, and errors. MATLAB `uitextarea` cannot bold individual fragments, so result highlighting uses separate MATLAB labels.
- Preserve Elapsed HH:MM:SS, progress footer, Open Harness, Fast Restart, and scrolling.
- MATLAB/Simulink interactive UI still requires runtime verification.


## v1.5.1 — Fix elapsed timer label/log type mismatch

- **PATCH:** Fixed Run Test timer failure caused by using MATLAB character-array arithmetic (`'Elapsed: ' + formatElapsedHMS(...)`) instead of text concatenation. All four time-display locations now use `sprintf`, including live updates, run completion, and error logs.
- Preserves `HH:MM:SS`, compilation monitor, progress footer, and Test Manager behavior. Added a static regression guard and MATLAB smoke checks for text formatting. Interactive runtime verification remains pending.

## v1.5.0 — HH:MM:SS run timer and app-wide task progress

- **MINOR:** Changed the Run Test elapsed counter and final run duration log to `HH:MM:SS` (hours may exceed 24), using `formatElapsedHMS.m` to avoid rounding up partial seconds.
- Added a **persistent progress bar at the bottom of the application**, visible in Setting, Run Test, Data, and on the welcome screen. It shows the active workflow stage for Reload Testcase, Build Harness, Load Testcase to Harness, Build Test, Run Test and Gen Report.
- Staged progress uses confirmed workflow milestones. During synchronous `run(tc)` the bar holds at a **Running** milestone until Test Manager returns; no fabricated real-time per-iteration percentage is displayed.
- Failure/cancel paths preserve the last completed milestone and report why the task stopped instead of displaying false success.
- Status, compile hierarchy, fast restart, output data, scrollable Run Log and bordered testcases are preserved. MATLAB/Simulink UI runtime verification is pending.

## v1.4.2 — Show all referenced models in Run Test compile monitor

- **PATCH:** Run Test now inventories the **complete Model Reference hierarchy**, including nested referenced models and Model block paths, before Test Manager begins the run. Uses documented `find_mdlrefs` with `AllLevels=true` and `IncludeProtectedModels=true` on the top Harness; no direct compile/status queries on referenced models.
- Displays count of unique models in the hierarchy and the list of reference names/paths in Run Log. A dependency inventory is explicitly **not** the count of models actually compiled.
- Keeps Test Manager diagnostic-derived compilation counts separate. When no authoritative count exists, the panel and log say **compile count: unreported** instead of showing only the top model or inventing a count.
- Keeps elapsed time, run status, Open Harness and scrolling Run Log unchanged. Runtime behavior still needs MATLAB/Simulink verification.

## v1.4.1 — Restore bordered testcase rows and simplify Run Log scrolling

- **PATCH:** Removed the Log height slider and fixed the Run Log panel to the lower-right half of the Run Test tab; the read-only MATLAB text area has built-in vertical scrolling for long logs.
- Restored a visible separate border around **each** Imported Test Case, preserving its checkbox, name, and **Open Harness** button.
- Preserved the visible vertical/horizontal separators, status/elapsed/compile monitor and report functionality.
- MATLAB UI runtime interaction still needs testing.

## v1.4.0 — Restore Run Test split panels and run monitoring

- Restored a visible vertical separator between the testcase list and the right-hand panes, and a horizontal separator between Test Settings and Run Log. Added a **Log height** slider to resize the right panes (25%–75% Run Log height).
- Added run status labels for Preparing, Running, Compiling, Compiled (Fast Restart), Processing results, Completed, Completed with Failures, and Error; model status transitions are logged when observable.
- Added a per-run elapsed clock in **whole seconds** and logged each iteration's `Duration` (seconds) from Simulink Test Manager when available. Test Manager's `SimulationInitialization` timing is logged per iteration when supported.
- Compilation reporting is deliberately evidence-based: a model compile/initialization status observed during the run is reported separately from an **actual compiled-model count**. Actual count is shown only when Test Manager diagnostic messages explicitly report it; otherwise the Log says it is unavailable. No fabricated counts.
- Timer-driven live display is best effort. MATLAB may defer timer callbacks while `run(tc)` executes synchronously; after completion the precise elapsed wall time is always displayed.
- All code paths clean up timers on completion, errors, project switches and app close. Requires interactive MATLAB/Simulink testing.

## v1.3.0 — Open Harness for each Run Test testcase

- **MINOR** backward-compatible feature: Run Test displays an **Open Harness** button beside each imported testcase.
- Opens the saved top-level harness and Signal Editor with that exact testcase's MAT scenario selected, including after Test Manager runs with another iteration.
- Keeps Run Test checkbox selection independent and does not rebuild or save model changes.
- Allows switching scenarios between Fast Restart simulations in stopped/initialized/compiled status; blocks when simulation is actively running.
- Manual MATLAB/Simulink UI and model simulation tests are required.


## Release management

Versions follow **Semantic Versioning 2.0.0** (`MAJOR.MINOR.PATCH`). The canonical version is in `VERSION`, retrieved at runtime by `simulinkTestingVersion.m`. See [`semantic.md`](semantic.md) for all versioning rules and release steps. Use `python tools/bump_version.py <patch|minor|major> --note "Description"` on the next release. Detailed release notes: [`CHANGELOG.md`](CHANGELOG.md).

## v1.2.82 — Simplify version rules into semantic.md and remove GitHub Actions workflow

- Release type: **PATCH**.

## v1.2.81 — Fix cursor slider position and Output drag-to-zoom gestures

- Release type: **PATCH**.

## v1.2.80 — Introduce semantic versioning (PATCH)

- Documented the criteria for compatible fixes, new capabilities, and breaking changes; prepared a repeatable bump, verification and release workflow.
- Aligned the runtime ToolVersion with the released artifact through one canonical VERSION file (previous versions had a stale hardcoded ToolVersion in `createBusTestHarness.m`).
- User-visible tool behavior is otherwise unchanged.

# Simulink Testing v1.2.79

## v1.2.79 — Drag-to-zoom pointer modes and SDI Fit shortcuts

- **Data → Input** and **Data → Output** share a dropdown with **Cursor**, **Zoom In**, **Zoom Time**, **Zoom Y**. In a zoom mode, click and drag across a waveform to select a region; a translucent selection rectangle previews the region.
- **Zoom In** selects both X and Y; X is synchronized on all shown subplots, Y affects only the chosen subplot. **Zoom Time** only selects X and updates all subplots. **Zoom Y** only selects Y on the chosen subplot.
- **Zoom Out** remains a one-click action, centered at the current time cursor. **Fit [ ]** / Space resets time and Y across plots; **Fit X** / Ctrl+Alt+T resets time only; **Fit Y** / Ctrl+Alt+Y resets Y on the focused subplot.
- Click a subplot/trace to focus it. Cursor mode retains the prior sample-time-snapped cursor behavior. **Esc** cancels an active drag.
- Existing top-level Project-menu mouse movement handler is temporarily suspended during drag, and restored at mouse-up. Shortcuts for unrelated application actions are passed through.
- Added static drag regression and an interactive MATLAB test checklist. **Not tested with MATLAB runtime** in this environment.

# Simulink Testing v1.2.78

## v1.2.78 — SDI-like zoom and fit tools in Data Input / Output (superseded by v1.2.79)

- Added **Zoom In**, **Zoom Out**, **Zoom Time** and **Zoom Y** to both waveform viewers in Data tab.
- Added **Fit to view**, **Fit to view in time**, and **Fit selected subplot to view in Y** in a Fit options dropdown.
- Click a waveform or subplot background to focus it. X-axis navigation is synchronized across visible subplots **within the selected tab**. Y navigation affects only the focused subplot, except Fit to view, which resets Y for every subplot.
- Zoom uses the cursor position as its X center, within the full testcase input time span. Fit Y uses actual waveform data, not the cursor marker or labels.
- Cursor time, sample-time snapping, Model/Expect waveform colors, matching overlays, and existing input/output signal selection remain unchanged.
- Static regression check: `python tests/check_zoom_controls.py`. An interactive MATLAB/Simulink test is still required.

# Simulink Testing v1.2.77

## Time formulas for inputs (I) and expected outputs (O)

Enter Value as Excel text. Use a leading equals sign for a plain ramp. It is optional for min and max. Both types accept all examples below.

- `= 5*CurrentTime` and `= 5*EnableTime` increase by 5 per second without a bound.

- `min(5*CurrentTime,3600)` gives 3595 at 719 s and 3600 from 720 s onward.
- `max(-5*EnableTime,-3600)` starts at zero on the assignment row and stops decreasing at -3600 after 720 s.

Use a scalar numeric signal with a numeric coefficient and, for min or max, a numeric limit. CurrentTime is measured in seconds from simulation start. EnableTime is measured in seconds from the row. The next assignment to that signal replaces the formula. Build and reload generate input and expected output samples at the harness fixed step, subject to the existing 250,000-step limit. Unit and Integration verification windows remain unchanged.

## v1.2.77 — Dynamic Value formulas in Excel testcases

The **Value** column for a scalar numeric input (`Type = I`) now supports two narrowly defined formulas (entered as Excel **text**, not a calculated Excel cell):

- `= 0.4*CurrentTime`: at simulation time `t` seconds, Value = `0.4*t`.
- `= 0.4*EnableTime`: starting at the update row's elapsed `Time(ms)` time `t0`, Value = `0.4*(t-t0)`; at activation it starts at zero.

A later row assigning the same signal another number, Base Workspace parameter, or formula **replaces the previous formula immediately**. All Time(ms) values are interpreted as consecutive durations; formula clocks and waveform samples use seconds. Input waveforms are discretized using the harness **FixedStep** and merged with the original Excel event times, with zero-order-hold interpolation. This is precomputed timeseries data in Signal Editor MAT; it is *not* a new Simulink MATLAB expression/evaluator block.

Formula values are range checked **before** casting; integer, boolean, enum, bus-array, non-scalar, or otherwise unsupported signals reject invalid updates. Unsupported or unsafe expressions (e.g., `= sin(CurrentTime)` or `= eval(...)`) are rejected; Excel cells must be stored as text (for example choose Text format or prefix an apostrophe when entering). A limit of 250,000 fixed-step samples per testcase protects against very large MAT files.

Both **Build Harness** and **Reload Testcase** use the same parsing, time grid, type/range checks, and formula override semantics. Existing Fast Restart behavior is unchanged: disk MAT verification does not guarantee the initialized Signal Editor cache reloaded.

`tests/test_time_formula.m` contains runnable MATLAB checks for parsing and time grid; `tests/check_time_formulas.py` performs source-level regression checks. MATLAB/Simulink integration has **not** been executed in this environment.

# Simulink Testing v1.2.76

## v1.2.76 — One merged Excel workbook per project

- Build Harness, Reload Testcase and Load Testcase to Harness write to the **same** `Input/Testcases_Merged.xlsx` instead of a separate `<source>_<sheet>_Merged[_N].xlsx` file per source worksheet/run.
- All selected source worksheets are combined as **separate sheets inside the one workbook**. This preserves multi-file/multi-sheet testcases and the duplicate-testcase-name checks in `readHarnessExcel`.
- Sheets receive stable collision-free names like `S001_Sheet1`, `S002_Sheet2`, etc., based on source reading order. Only sheets containing selected testcases are included.
- The workbook is written to a temporary file and replaced at the fixed path only after every sheet succeeds. Source Excel files are never modified.
- After a successful harness/MAT operation, legacy generated merge files corresponding to the input source sheets are cleaned from the project Input folder. Other Excel files are untouched.
- MAT-only Reload and Fast Restart behavior is otherwise unchanged; external MAT changes may still not be automatically reflected in the Signal Editor compiled cache.
- Requires MATLAB/Simulink runtime testing; static checks are provided.

# Simulink Testing v1.2.75

## v1.2.75 — Remove referenced-model compile from Fast Restart MAT Reload

- Fixed `Cannot call this API on the referenced model ... use the topmost model in the compiled hierarchy` during **Reload Testcase**: the MAT-only path no longer calls `load_system` / `get_param` / `feval(..., 'compile')` on the referenced model.
- The MAT-only path now reads the existing `Simulink.SimulationData.Dataset` structure and updates **only existing scenario bus leaf timeseries** using Excel Value/Time. It checks Excel signal mapping against the stored Dataset, validates datatype/range/parameter values before writing, and preserves unselected scenarios.
- A new/ambiguous signal, bus, or scenario is rejected with a clear instruction to use **Load Testcase to Harness**; the existing MAT remains unchanged.
- The harness Fast Restart setting and Signal Editor parameters are untouched. Accept `stopped`, `initialized`, and `compiled`, but block active simulations.
- A successful write verifies MAT content **on disk**. MATLAB's compiled Signal Editor cache reuse / refresh **is not guaranteed** by external MAT edits and requires a runtime simulation test.
- Tests: Python static checks and standalone MATLAB regression fixture provided. MATLAB/Simulink is not available in this environment.

# Simulink Testing v1.2.74

## v1.2.74 — Allow compiled Fast Restart state during Reload Testcase

- MAT-only Reload Testcase permits `SimulationStatus` `stopped`, `initialized`, and `compiled`, checking both before and after loading the harness.
- Active states such as `running`, `paused`, `initializing`, and `stopping` remain blocked.
- Does not change Signal Editor block parameters, the harness model, or its Fast Restart setting.
- The updated MAT values are verified on disk, but an already-compiled Signal Editor's in-memory data cache is **not** verified. Run Test output must be checked to confirm new Value/Time was consumed.
- No MATLAB/Simulink runtime test has been performed in this environment.

# Simulink Testing v1.2.73

## v1.2.73 — Reload MAT while Fast Restart is initialized

- **Reload Testcase** permits MAT-only updates when the harness `SimulationStatus` is `stopped`, `initialized`, or `compiled`. Other simulation states (running, paused, initializing, etc.) are blocked with the exact state in Build Log.
- Reload preserves the loaded harness, its FastRestart setting, Signal Editor `Filename` and `ActiveScenario`; it does not call `set_param` or `save_system` to force a MAT reload.
- After atomic MAT replacement, verify the *actual saved Dataset values* for each updated scenario. On a verification/write error, restore the previous MAT backup.
- Build Log distinguishes **verified MAT values on disk** from **unverified Signal Editor runtime cache**. An initialized model may still use cached data; the next simulation output must be checked before relying on it.
- **Important:** MathWorks documents editing Signal Editor data under Fast Restart, but does not guarantee that an arbitrary external MAT overwrite forces an initialized Signal Editor block to reread it. This change removes the overly strict guard; it does not prove reuse of compiled state across separate Test Manager runs.
- MATLAB/Simulink runtime testing is still required.

# Simulink Testing v1.2.72

## v1.2.72 — Reload Testcase automatically updates MAT

- **Reload Testcase** refreshes the Excel File/Sheet/Testcase list and automatically updates every already-imported scenario in the Signal Editor MAT using current Excel Value/Time. No checkbox selection is required for this fast path.
- The MAT-only path validates signal names, datatypes, dimensions and bus structure before writing; it preserves the harness model, existing unselected MAT scenarios and its Fast Restart setting. New scenarios are not imported automatically; the Build Log identifies that a structural import is needed.
- **Load Testcase to Harness** updates the saved harness in place using all Excel testcases. Save manual edits and stop simulation first. The tool refreshes Model block ports, replaces Signal Editor and Test Assessment, and reconnects retained editor signals. Use Build Test when the iteration list changes.
- If no harness exists, Reload Testcase only refreshes the Excel list and directs the user to Build Harness.
- Actual Signal Editor MAT cache refresh and compile reuse between separate Test Manager runs require MATLAB runtime testing.

# Simulink Testing v1.2.71

## v1.2.71 — Repair testcase MAT reload with Fast Restart on/off

- Fix syntax error in `validateScenarioUpdate.m` when finding Dataset variables.
- `Load Testcase to Harness` updates the existing Signal Editor MAT without changing `Filename`, `ActiveScenario`, or saving the harness, for either Fast Restart setting.
- Allow MAT-only updates when the harness is dirty, but reject an actively running simulation.
- Stage and validate the new MAT; retain a backup and restore the original MAT if writing or validation fails.
- Do not claim the model reuses compilation or refreshes previously cached signal data across independent Test Manager runs; verify the new values in the next simulation. If the running/initialized environment caches old MAT data, finish the Fast Restart session before restarting the test.

# Simulink Testing v1.2.71

## v1.2.71 — Smart Fast Restart-compatible testcase MAT updates

- **Load Testcase to Harness** checks the incoming Signal Editor Dataset scenarios against the current MAT file **before** writing data. A change limited to Time / Value / number of samples is accepted if bus field names, types, per-sample dimensions, and Dataset port names/order remain the same. Incompatible changes abort with the exact signal path and instructions to **Build Harness**, leaving the original MAT file intact.
- MAT updates are staged and backed up. When harness `FastRestart=on`, the import updates its MAT file **without changing the Signal Editor filename or saving/rebuilding the harness**. When Fast Restart is off, the previous conservative filename-rebind path is retained. These behaviors aim to avoid unnecessary recompilation, not to override Simulink's own compile decisions.
- If new scenarios are imported, Setting Build Log says to use **Build Test** to add corresponding Test Manager iterations.
- **Run Test** performs a preflight that the currently linked Signal Editor MAT file exists and includes all selected scenario datasets; missing or stale links cause a clear error rather than silently testing an old scenario list.
- `Reload Testcase` remains a preview-only Excel refresh and does not change the MAT file.
- **Limitation:** updating an external MAT file does not guarantee an already-initialized Signal Editor block rereads it without recompilation. Test Manager Fast Restart primarily reuses compilation *between compatible iterations within a run*. Reuse across separate `run(tc)` calls depends on the MATLAB release, run lifecycle, and cached state. Verify with a representative model that the new waveform is actually used. If Simulink will not refresh the data, disable Fast Restart, reload/reinitialize and run again (which may compile).
- Checked with Python static smoke tests and ZIP integrity; **MATLAB/Simulink execution has not been performed**.

# Simulink Testing v1.2.69

## v1.2.69 — Output Signal comparison highlighting

- In Data → Output, each row of **Output Signals (Excel)** is colored light red if the logged Model output and Signal Editor Expected output differ at any discrete step in the testcase input timeline.
- Rows are colored light green only if both Model and Expect are available, paired unambiguously and their values match throughout that timeline.
- Missing or ambiguous Model/Expect signals and unreadable/non-scalar waveforms retain a neutral background, never a false green status.
- Comparison is exact and uses zero-order hold across the union of recorded sample times. Coloring is informational, not a substitute for Test Manager assessments or tolerance-based verification.
- Highlighting updates when you change the selected output testcase or refresh Run Test results. It is independent of the signal Plot checkboxes.
- Existing Model (red), Expect (purple), matching segments (green), cursor and plot functionality remain unchanged.
- Changes are viewer-only: no Build Harness or Build Test is necessary. MATLAB runtime validation is still required.

# Simulink Testing v1.2.68

## v1.2.68 — Sync Fast Restart on Harness and Test Manager

- The **Fast Restart mode** checkbox in Run Test now updates the loaded harness model via `set_param(harness, 'FastRestart', 'on'/'off')` and the Test Manager test case `FastRestart` property. The latter governs running its iterations in Fast Restart.
- The same synchronization is applied before Run Test; signal logging configuration is performed first. If no harness/MLDATX exists when checking the option, the selection is retained and applied on Run Test when available.
- If immediate synchronization to a built Test Manager file fails, the UI selection and loaded harness FastRestart state are rolled back and a diagnostic alert is shown. Model fast-restart state is a runtime state; the tool does not recompile the model merely by checking the box.
- Requires validation in MATLAB/Simulink for the installed release and model configurations.

## v1.2.67 — Separate Excel preview refresh from Signal Editor MAT import

- **Reload Testcase** (Setting): re-read all currently selected testcase Excel workbooks, refresh the File → Sheet → Testcase checklist and its imported-name preview; do **not** write the Signal Editor MAT file or rebuild the harness. Current individual checkbox selections are preserved for matching workbook/sheet/testcase entries.
- Rename the previous **Load Test Case** action to **Load Testcase to Harness**. This action uses only the ticked Excel testcases, upserts their scenario datasets into the existing `<Harness>_Inputs.mat` generated by Build Harness, and preserves unselected scenarios. The harness must already exist; it never creates a second harness.
- The existing MAT update path validates input/output datatypes, parameter values, scenario bus interface and duplicate names. To ensure the Signal Editor refreshes its scenarios, the current implementation may refresh/save the harness model reference to that MAT file; the testcase waveforms are stored in the MAT file, not a new harness model.
- After a successful MAT import, stale Data/Gen Report results are cleared. An Excel-only Reload Testcase does not discard existing test results.
- **Fast Restart:** Changing just the values or times of compatible Signal Editor signals normally does not require recompilation **between simulations**, but MATLAB must actually reload the modified MAT/scenario before the next run. Changes in datatype, dimensions, model sample time, or structure require a new compile. The tool does not claim that a running/initialized model will automatically notice arbitrary disk edits; stop/reinitialize as needed.

## v1.2.66 — Fix Run Test status UI collision on re-import

- Fixed another MATLAB nested-function shared variable collision: `status` held the Setting `uilabel`, but `runTest` also used `status` for each iteration outcome. After Run Test, the label was overwritten by a string and `processHarness` failed at `status.Text` on Load Test Case.
- Use separate `statusLabel` (the UI handle) and `iterationStatus` (the result text). The earlier `buildLogArea` separation from v1.2.65 is preserved.
- Added `tests/check_ui_handle_collisions.py` to detect accidental reassignment of GUI handles in `BusHarnessApp.m` during future edits.
- To clear the already corrupted in-memory nested workspace, close the old GUI and run `clear BusHarnessApp` before reopening.
- This is a source-level fix; MATLAB runtime testing is still required.

## v1.2.65 — Fix Load Test Case error after Run Test

- Fix the MATLAB nested-function variable collision in `BusHarnessApp.m`: `updateTestLogLine` previously used `messages` as a temporary string array, overwriting the Setting Build Log `uitextarea` handle after Run Test. Rename the UI control to `buildLogArea` and use `logLines` for the Run Test array.
- Re-importing selected Excel testcases through **Load Test Case** after **Run Test** now preserves the Build Log control and reaches the existing Create/Update scenario workflow. No change to merge, datatype checks, or simulation logic.
- Close the previous app and run `clear BusHarnessApp` before launching v1.2.65 to discard stale nested-function state.
- Source-checked only; not runtime-tested in MATLAB/Simulink.

## v1.2.64 — Multi-sheet import, hierarchical selection and strict value ranges

- Reads **all testcase sheets** in each Excel workbook (sheets without a `testcase_name` header are skipped). Test Common workbooks continue to use their separate reader.
- **Setting → testcase load:** checkbox rows grouped as **File → Sheet → Testcase**. Checking a file checks all child sheets/testcases; checking a sheet checks its testcases. Unchecking individual cases updates the parent state. Existing **Select All / Deselect All** is retained.
- Detects duplicate testcase names **across sheets and across files**, case-insensitively. **Build Log** reports the name and both Excel locations, and aborts the import. Duplicates are listed in the preview warning.
- Both `Type = I` and `Type = O` values are range-checked **before conversion to the bus signal datatype**. Examples: `uint8` requires `0..255`, `int16` requires `-32768..32767`, `boolean` requires `0/1`; out-of-range values and noninteger values for integer signals abort Build Harness/Load Test Case and show testcase, signal and Excel row in Build Log. Base Workspace parameters are validated after resolving their values.
- The import is **atomic** at testcase-batch level; if any selected testcase fails validation the batch does not complete. The tool has not been executed in MATLAB in this environment.

## v1.2.63 — Base Workspace parameters in Excel Value
- Excel `Value` cells may contain a MATLAB Base Workspace variable name (e.g. `TargetSpeed`) instead of a numeric or Boolean literal.
- Supported variables include plain numeric/logical/enum values and `Simulink.Parameter` objects (using their `.Value`). Existing numeric, Boolean and enum-member literals still work.
- The tool resolves values when creating or reloading Signal Editor testcases (including workbooks assembled from common functions); Excel expressions are **not** executed.
- If a variable is missing, empty, non-numeric where numeric is required, or has an incompatible dimension, Build Log shows the testcase, Excel row, signal path and parameter name. Import is aborted without reporting false success.
- Static/source validation only; actual Base Workspace behavior must be verified in MATLAB.

## v1.2.62 — Generate Test Manager reports
- A **Gen Report** button appears in Run Test only after the current project has completed a Run Test with available iteration results.
- The button opens a report options dialog (PDF, DOCX or ZIP; include all/pass/fail; title, author, plots, errors, coverage and launch setting), then calls the supported `sltest.testmanager.report()` API.
- Reports are saved to `<project>/output/<project>_TestReport.<extension>`, with a replacement confirmation for existing reports. A separate **Open Test Manager** button gives access to the native Test Manager interface.
- MATLAB does not document a public API for opening the native Test Manager report-options dialog directly; the tool supplies its own options dialog rather than using unsupported internal APIs.
- The report action is reset on new/open/close project, Build Test replacement and before each Run Test. Existing build, running, Data tabs and report generation are otherwise independent.
- **Validation:** ZIP integrity, source assertions and static checks only. Real MATLAB/Simulink GUI execution remains to be verified.

## v1.2.61 — One Test Manager file per project
- Build Test writes only `output/<Model>_Tests.mldatx`; no numbered `_2`/`_3` versions.
- When any `.mldatx` exists in the project's `output` folder, display **Replace / Cancel** (Cancel is the default).
- Cancel preserves existing file(s) and the project link unchanged.
- Build the new test file in a temporary directory, then replace the project-owned `.mldatx` file(s). Backups are restored if install or project-save fails.
- On successful replacement, retain exactly one `.mldatx` in `output` and update the project's `TestManagerFile` reference.
- Other Test Manager files loaded in MATLAB are not cleared. No harness or scenario modification.
- Not runtime-tested in MATLAB/Simulink; test with a backup of the project.

## v1.2.60 — Colored Output testcase statuses
- Remove the redundant PASS CASES / FAIL CASES list from Data → Output.
- Color the testcase rows in the single-selection checkbox table: light red for Failed, light green for Passed.
- Preserve totals and Pass/Fail counts above the table; keep search and one-case-only selection.
- Refresh colors whenever a search filter or Run Test result changes. Older MATLAB versions without table styling continue to show test statuses in text.

## v1.2.59 — Select All testcase

- Setting → **testcase load**: nút **Select All / Deselect All** để chọn/bỏ chọn toàn bộ testcase từ Excel.
- Run Test → **Imported Test Cases**: nút **Select All / Deselect All** để chọn/bỏ chọn toàn bộ testcase đã import.
- Nút tự đồng bộ với trạng thái checkbox, bị vô hiệu khi danh sách rỗng hoặc tool đang xử lý.
- Hai danh sách chọn độc lập; không thay đổi phần Data Input/Output.


## Data Output timeline and cursor synchronization

- Both Data Input and Data Output derive their timeline from the input signal samples of the same Signal Editor scenario / testcase. Output no longer picks its duration from partial Model or Expect logging.
- All plotted signals for that testcase use the same X axis limits.
- Slider drag, slider release, plot click and entered Time + Enter now share the same sample-time snapping function (`alignTimeToSample`). E.g. Ts=0.01 sec: 0.023 sec snaps to 0.02 sec.
- If an older scenario has no readable input samples, each tab retains a waveform-duration fallback; no fabricated source-model sample time is introduced.
- No harness/test rebuild required; this only changes the Data viewer.
- Not runtime-tested in MATLAB; please verify with a real fixed-step model.

---

# Simulink Testing v1.2.57

## Data > Output fixes

- Output testcase selection is a single-select checkbox table, matching Input.
- Run Test registers Model Under Test output ports as Test Manager logged signals (one named `DataViewer_ModelOutputs` set, reused on repeat runs).
- Reads TestIterationResult `getOutputRuns` using SDI `getAllSignals`, including bus children, with a fallback to indexed signals.
- Displays the real Model trace only if recorded data is available and the signal name matches an Expected signal. No fabricated Model values.
- When Model data is unavailable or names do not match, Data > Output explains this using the recorded names and Run Test diagnostic text.
- Expected, Model, and matching overlay use the existing purple, red, and green presentation and shared cursor.

**Verification:** source inspected and ZIP integrity tested, but cannot execute MATLAB/Simulink in this environment. Run Test again after installing, since logging changes apply only to new runs.

---

## v1.2.52 — Harness fundamental sample time + cursor tick alignment

- Build Harness sets its `FixedStep` to the fundamental fixed-step size resolved from the referenced source model, rather than leaving `auto`.
- If the source model uses `auto`, try the compiled step, then periodic sample-time information. If a positive step cannot be resolved, report a precise error instead of silently assuming a rate.
- Data viewer retrieves the harness fixed step in seconds, with fallback to the referenced source model for older harnesses.
- Slider drag and typed Time + Enter both snap to sample ticks (e.g. Ts=0.01 s: 0.02 is valid; 0.023 -> 0.02). Cursor line and signal readout update together.
- Rebuild Harness for the solver change to take effect. This rebuild may recreate the generated harness; retain a backup of hand edits.
- Static checks only; actual MATLAB/Simulink runtime is not available here.

## v1.2.48 — Fix testcase selection in Data tab

- Fix empty Input checkbox table despite available testcase count.
- Independently refresh Input and Output lists and display diagnostics for table errors.
- Select first testcase by default in both tabs.
- Retain selected Run Test cases even if SDI output cannot be extracted; mark them Unknown rather than falsely Pass/Fail.
- No change to Build Harness, Excel import, or test execution.

## v1.2.45 — Fix Data Input/Output: Unrecognized field name "Name"

- Signal Editor scenarios created by this tool store each Dataset element as a plain struct of timeseries, not necessarily a Simulink.SimulationData.Signal object.
- Read element names from Dataset.getElementNames() instead of accessing the nonexistent struct.Name.
- Flatten nested bus structures directly; maintain input and *_Exp root names for filtering/matching.
- This applies to Input and Expected Output display. Model output still requires signal logging.
- Static source checks completed; MATLAB/Simulink runtime verification is not available in this environment.

## v1.2.44 — Data viewer signal parsing fix

- Read nested bus signals stored as structures of `timeseries`, scalar structs and numeric array leaves.
- Read bus-valued SDI output signals instead of discarding everything except scalar timeseries.
- Source Signal Editor data from the MAT file attached to the active harness where possible.
- Keep input signals separate from `_Exp` expected output buses.
- Show a reason when scenario data is absent or not compatible.
- Requirements: MATLAB, Simulink, Simulink Test. Signal logging must be enabled and actual output available from Test Manager for a red Model trace.
- If outputs are not logged, expected data can still appear in purple; missing model data is not treated as a passing comparison.
- Static source validation only: MATLAB/Simulink execution was not available for this build.

# Simulink Testing v1.2.43

1. Extract the ZIP and add this folder to the MATLAB path.
2. Open the MATLAB Project that provides the source model, data dictionary and dependencies.
3. Run `BusHarnessApp`. Click **New Project** on the welcome screen or choose it from **MENU → Project**.
4. In the save dialog, choose the parent folder and enter a filename such as `AGS.prj`.
   The app creates `AGS/AGS.prj` and the folders `AGS/input/` and `AGS/output/`.
5. Select the Simulink model and Excel workbooks. The app derives the harness name from the model.
   The app saves these selections automatically. Use **MENU → Project → Save Project** to save the current project on demand.
6. Tick the desired Excel test cases in **Excel Test Cases Not Yet Imported to Signal Editor**, then click **Build Harness**. The app saves the harness and Signal Editor MAT file in `input/`.
7. Use **Open Project** to select the saved `.prj` file.
   The app restores the saved selections and reads the test case list. **Open Harness** opens the latest saved harness.

**Close Project** offers Save, Don’t Save, and Cancel. Don’t Save skips the final write. Changes already saved automatically stay in the project file.

The app stores the path to the selected workbook in the project file and uses the workbook at that location. It also refers to the source model at its original location.
The `output/` folder is reserved for future reports. Older projects can still open saved files
under `testcases/` and `harness/`. The app requires MATLAB, Simulink and Simulink Test.

In Excel, start each testcase with its name in Testcase_name and close it with End in the same column on a separate row. The starting row can contain I or O data. Blank time cells reuse the last cumulative time within the testcase.

Use the circled plus button to add Excel files. Select files in the list and use the circled minus button to remove their paths. Harness generation imports only the checked testcase blocks from the listed workbooks. Test case names must be unique across the workbooks.

The app displays filenames and retains the full paths in the project. Harnesses use Model_Harness, Model_Harness_2, Model_Harness_3, and so on when names are taken.

## Common functions and reloading

- Add one or more workbooks under **Test Common Files**. Sheet 1 uses the same columns as test cases, with **Function common** in place of **Testcase_name**. Start each function with its name and finish it with **End**. Function names must be unique across the selected common workbooks.
- In a testcase, put **Func** in **Type** and the common function name in **Bus**. The app looks through sheets with a **Function common** header in the selected common files. Name matching ignores case, surrounding whitespace and invisible formatting marks.
- The app replaces the Func row with the matching function's rows from **Time(ms)** onward, including **Description**. It retains the testcase name if the call starts the testcase and leaves the testcase's own **End** in place. The common time cells are copied directly and interpreted as relative delays in the merged testcase. A time on the replaced Func row is replaced too.
- Both actions write one **<workbook>_Merged.xlsx** per testcase workbook to **input/** and use those files to load scenarios. If the filename is taken, the app adds a numeric suffix. The exports contain values from the testcase's first sheet and the expanded common rows.
- **Build Harness** uses the current workbook selections. After building a harness, use **Load Test Case** to import checked pending cases into the existing Signal Editor without deleting previously imported scenarios. It retains the existing blocks, connections and Test Assessment rules. Use **Build Harness** if the workbook changes the Signal Editor bus interface or requires different verification rules. Save any harness edits and stop simulation before reloading.

The tabs appear when a project is open. The **Setting** tab contains the project and harness workflow. The **Run Test** tab lists imported test cases with checkboxes and has a separate run log.

1. Build or load the harness scenarios from **Setting**.
2. Click **Build Test** under **Run Test** to save a new Test Manager file to the project's **output/** directory. It contains one simulation test for the harness, with one iteration per saved Signal Editor scenario.
3. Tick one or more cases and click **Run Test**. The app runs only those iterations and reports their outcomes. It restores the iteration enable settings after the run.

Before running, set **Fast Restart mode**, **Simulation Mode** (default Normal), and **Enable Coverage** in **Test Settings**. When coverage is enabled, choose the metrics to collect. Coverage settings apply at the Test Manager file level and include the referenced model under test. The app saves these options to the test file before running the selected iterations. The controls reset to their defaults when a project opens.

## v1.2.33 fix: Run Test iteration result logging

- Use the documented `TestIterationResult.Name` property instead of assuming
  every MATLAB release exposes `TestIterationResult.SignalEditorScenario`.
- Show readable iteration outcomes (Disabled, Incomplete, Passed, Failed)
  when the result API returns numeric outcome codes.
- Include failure error messages in the Run Log when available.
- No changes to Test Manager iteration creation, run settings, or harness logic.
- Requires validation in the target MATLAB/Simulink installation.

## v1.2.34: Run Test log progress and summary

- Show a single `Running: 0/N` row, updating to `1/N`, etc. as returned iteration results are processed.
- Replace the overall `Test outcome` message with `Test Result: X Pass | Y Fail`.
- Also report Incomplete, Disabled and Unknown outcomes if present, rather than counting them as failures.
- **Limitation:** MATLAB `run(tc)` is synchronous, so the progress count updates during **result processing after simulation**, not live as each simulation finishes. This preserves Fast Restart behavior and the existing single Test Manager run.
- Requires validation in MATLAB with Simulink Test.

## v1.2.35: Selective Excel testcase import

- The **Setting** tab contains a checkbox table of Excel test cases that are not yet in the saved Signal Editor scenario MAT file. Imported cases are still shown in **Run Test**.
- Tick desired pending cases. **Build Harness** imports only selected cases when creating a new harness; **Load Test Case** appends only selected pending cases to the existing harness, keeping prior MAT scenarios.
- After an import, the pending list refreshes, moving newly imported cases into the **Run Test** list.
- Import selection is temporary (not persisted to the project). The imported state comes from the saved Signal Editor MAT file.
- A changed input bus interface still requires a new harness. Test Manager iterations must be refreshed using **Build Test** after adding scenarios.
- A case already imported cannot be reimported/updated from this pending list; editing already-imported scenarios is not supported by the selective import workflow.
- Requires validation with MATLAB / Simulink Test.

## v1.2.36
- Setting: rename pending Excel scenario panel to `testcase load`.
- Display `testcase load` and `Build Log` side-by-side with equal (50/50) horizontal width.
- No changes to import or run behavior.


## v1.2.37 - Excel testcase preview fix
- The **testcase load** table previews testcase names immediately when an Excel file is added or a project opens.
- Preview does not expand `Func` rows and therefore works without Test Common Files.
- Newly added pending testcases are checked by default; existing checkbox choices are preserved during refresh.
- **Load Test Case / Build Harness** still require the referenced common functions; add their workbook under **Test Common Files** if an import reports a missing function such as `Func_a`.


## v1.2.38 - Selective testcase create/update

- `testcase load` always shows every testcase in the Excel workbook, including cases already imported into Signal Editor. Checkbox selections persist across refreshes.
- `Load Test Case` performs an upsert by scenario name: selected existing scenarios are replaced with Excel data, selected missing scenarios are created, and unselected scenarios remain unchanged.
- The Run Test list continues to show only the scenarios currently present in Signal Editor. Use **Build Test** after creating new scenarios to synchronize Test Manager iterations.
- A full Excel parse still requires referenced Test Common Files, when used.


## v1.2.39
- Build Harness reuses a saved existing harness rather than creating _2/_3 duplicates; use a fresh project to generate a separate harness.
- Setting Build Log shows only success/failure, selected testcase counts, and error message.
- Load Test Case uses the same compact reporting. Counts are atomic batch counts, not per-testcase partial success.
- Existing harness updates require a compatible Signal Editor signal interface; changes require a separately planned rebuild.

## v1.2.40: Harness naming based on input folder

- Build Harness chooses `<Model>_Harness` if no harness `.slx` or `.mdl` with that name exists in the current project's `input/` folder; otherwise it tries `_2`, `_3`, etc.
- Only model files in that `input/` folder reserve a suffix. Loaded models, model files elsewhere on the MATLAB path, and leftover `_Inputs.mat` do not force a higher suffix.
- If the chosen name is still loaded in MATLAB after its file was deleted, the build reports a clear error requesting that the open model be closed first (rather than silently generating `_3`).
- The existing-harness reuse behavior is unchanged: a saved project harness still present on disk is updated, not duplicated.
- Validate in MATLAB / Simulink.

## v1.2.41: Build Test duplicate-name diagnostics

- Check scenario names from the Signal Editor MAT file for duplicate/empty values before creating Test Manager objects.
- Remove the automatically created default Test Suite before creating the named suite and test case.
- The Build Test log now identifies the failing step, for example `adding iteration "Test_demo1"`, instead of showing only a generic duplicate-name error.
- Do not overwrite existing Test Manager files or modify Signal Editor data.
- Requires validation in MATLAB/Simulink Test.


### v1.2.42
Build Harness replaces previously generated harnesses for the selected model with one canonical `<Model>_Harness.slx`. Old matching harness files are archived temporarily and removed only on successful build; on failure they are restored. Unsaved or running harness models must be saved/stopped first. Load Test Case remains an upsert without rebuilding.

## v1.2.43: Data inspector

- New **Data** main tab with **Input** and **Output** subtabs. Data lists the
  iterations from the most recent Run Test in this application session.
- Search by testcase name and select one testcase at a time.
- Input plots the associated Signal Editor MAT dataset with one signal per axis,
  signal name in the axis panel header and a shared cursor.
- Output lists Pass/Fail totals and per-iteration outcomes. Output compares
  recorded SDI output signals with `_Exp` values from the Signal Editor scenario.
  Model = red; Expect = purple; exact matching sample intervals = green.
- Run Test attempts to enable data logging on the Model Under Test output lines.
  Output plots still require compatible SDI signals in `getOutputRuns`.
  If logging is unavailable or signal names do not match,
  the application leaves Model data unavailable instead of inventing it.
- Scalar numeric/logical time series are supported; some nested buses and
  non-scalar dimensions require additional conversion in later releases.
- The global cursor snaps to the model FixedStep when fixed-step is numeric;
  otherwise the original time stamps are retained.
- This version was inspected statically, not run inside MATLAB.


## v1.2.46 - Data viewer visibility and diagnostics

- Data Input/Output viewer now keeps an always-visible diagnostic line.
- Plot rendering exceptions are displayed instead of leaving the waveform panel blank.
- Each signal is plotted independently; one malformed signal does not hide the others.
- Waveform grid explicitly allocates one row per signal.
- When a scenario MAT file or output recording is missing, the source/path issue is shown.
- This build has not been run in MATLAB; validate with actual scenario MAT and Test Manager results.


## v1.2.47 - Excel-filtered Input plots
- Data > Input: only one testcase is selected at a time using the Test Cases checkbox table.
- Signals and Waveforms: new Input Signals (Excel) checkbox table; defaults to no plotted signals.
- Signal list is read from the selected testcase's Type=I rows, using its Bus and Signal columns.
- Only checked signals are plotted, preventing the entire model bus from being graphed.
- Works as a lightweight preview even if a common-function workbook is unavailable.
- Output tab retains existing behavior.


## v1.2.49 – Data chart cursor compatibility fix

- Replace `xline` with ordinary `line` cursor in UIAxes to avoid internal text-position dimension errors in certain MATLAB versions.
- Preserve time cursor movement by updating `XData` instead of `ConstantLine.Value`.
- Include plotting phase and MATLAB stack location in error messages if another plotting operation fails.
- Reuse the next available plot row if an individual signal fails, so valid signals can still display.
- No changes to Build Harness, Build Test, Load Test Case, or Run Test.


## v1.2.50 – Data waveform inspector display

- Input waveform is a blue step plot with X and Y grid lines and the signal name in the plot panel title.
- Place sample values next to the vertical cursor at their waveform height, rather than in a bottom readout.
- Output shows distinct red Model and purple Expect sample labels beside the cursor.
- A numeric time entry next to the slider accepts seconds and moves the cursor; moving the slider updates the entry.
- Time is snapped to the model's configured sample interval when available, with bounds enforced.
- This source has not been executed in MATLAB; verify on the target MATLAB release.


## v1.2.51 – Numeric cursor time correction

- Entering time in the numeric field and pressing Enter now positions the slider and waveform cursors at that exact time, bounded by the signal duration.
- Slider movement continues to snap to the model sample interval when available.
- Numeric time entry intentionally does not round to the model's sample interval; the displayed signal value remains a zero-order hold sample at the requested time.
- MATLAB runtime testing is still required.


## v1.2.53 – Output waveform rendering reliability

- Normalize Model and Expect timeseries to scalar waveform vectors before plotting.
- Draw the red Model and purple Expect traces before optional equality overlay and cursor labels.
- If optional green matching segments or a UIAxes cursor label fails, retain the plotted traces rather than clearing the entire chart.
- Initialize text labels with scalar coordinates and a non-empty placeholder; skip labels with a warning if the MATLAB release rejects them.
- Preserve all existing testcase selection, input plotting and solver sample-time behavior.
- MATLAB execution verification is still required.


## v1.2.54 - Data Output waveform fix

- Output has its own checkbox table of Type=O signals from the selected Excel test case. One testcase is selected at a time, and no output signals are plotted until explicitly checked.
- If the Excel output list is unavailable, the table falls back to expected `_Exp` signals in the selected MAT scenario.
- Output waveforms use separate UI labels for Model/Expect cursor values instead of UIAxes `text()` objects, avoiding the recurring `Dimensions of position argument...` graphics-text exception. The plotted Model/Expect lines remain red/purple, with equality overlay green.
- Errors display MATLAB stack location when available.
- To reload: `clear BusHarnessApp testDataViewer readHarnessExcelOutputSignals`; then launch `BusHarnessApp`. Run Test again before inspecting Output.
- MATLAB runtime verification still required.


## v1.2.55 — Output signal pairing and plot fix

- Fixed the `pairOutputs` failure reported at line 756: MATLAB string comparison `leaf == '.'` was incorrectly used as a character index. Names are now normalized as full paths, matched exactly first, then by unique bus/path suffix, finally by an unambiguous leaf.
- Model output and `_Exp` scenario signal are drawn on the same `uiaxes`, with red Model, purple Expect, and green exactly matching segments. Ambiguous or unavailable logged Model data remain missing instead of being silently paired to a different signal.
- Output axes use Input's grid, step plotting, shared slider/time cursor, and in-axes value tags. The Excel Output Signals checkbox list from v1.2.54 remains in place.
- No changes to Build Harness, Build Test, or Run Test. No rebuild of the harness is required for this viewer-only fix.


## v1.2.56 — Missing Model output diagnostics and logging

- Enable `SignalLogging` on the Simulink Test Manager test case before running it, in addition to marking the Model Under Test outputs for logging.
- Collect and retain the precise Test Manager/SDI logging status for each iteration. Exceptions are no longer silently discarded.
- Display an explicit Model-missing diagnostic with names of available logged signals; never synthesize Model samples from Expect.
- Build Log prints a diagnostic when no Model samples were collected.
- `Data -> Output` still plots Expect alone when Model is unavailable, but indicates why Model cannot be compared.
- Requires **Run Test again** after installing the update; building harness is not necessary.
- The MATLAB runtime and actual output logging in the user's project must still be verified.
