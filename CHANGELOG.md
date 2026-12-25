# Changelog

Significant changes are recorded here in [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) style and versions follow [SemVer](https://semver.org/).

## [2.4.1] - 2026-12-25

### Fixed
- Keep testcase inspection available during full runs and restore all actions on completion

## [2.4.0] - 2026-12-18

### Added
- Combine harness and test messages in one full-width Execution Log and fix keyboard shortcuts in the single-screen viewer

## [2.3.0] - 2026-12-18

### Added
- Mirror Fast Restart changes from the open harness in Test Settings

## [2.2.3] - 2026-12-18

### Fixed
- Disable idle Fast Restart before Build Harness and keep the saved Run Test preference

## [2.2.2] - 2026-12-18

### Fixed
- Center a larger red SVG remove icon in each waveform row

## [2.2.1] - 2026-12-18

### Fixed
- Keep Build Log and Run Log side by side at full height when resizing

## [2.2.0] - 2026-12-18

### Added
- Show Input and Output only through View Signals and add draggable workspace and log dividers

## [2.1.0] - 2026-12-18

### Added
- Stack compact waveforms with a fixed time ruler, aligned cursor and small red remove controls

## [2.0.0] - 2026-12-18

### Changed
- Build all Excel cases, select visible ranges with Shift and retire Off from Integration verify

## [1.22.0] - 2026-12-18

### Added
- Select imported testcases by workbook and sheet in Test Explorer

## [1.21.0] - 2026-12-18

### Added
- Combine Test Explorer, Signals and Test Viewer in one workspace with project settings and scoped actions

## [1.20.0] - 2026-12-17

### Added
- Show inputs and outputs together in Data with a shared testcase, cursor and zoom

## [1.19.2] - 2026-12-17

### Fixed
- Use scalable rounded-square SVG add and remove icons for Test Case and Test Common workbooks.

## [1.19.1] - 2026-12-17

### Fixed
- Filter the Output Signals table while typing and preserve hidden selections, row colors and plotted waveforms.

## [1.19.0] - 2026-12-17

### Added
- Group imported testcases by workbook and sheet with search, iteration verdicts, and per-case run, update and open actions.

## [1.18.0] - 2026-12-17

### Added
- Unify Run Test settings, show per-output verification intervals, and floor floating-point values for unsigned integer signals.

## [1.17.1] - 2026-12-16

### Fixed
- Use model-local coverage overrides for configuration references and log actual settings when Test Manager must handle coverage.

## [1.17.0] - 2026-12-15

### Added
- Support the same plain and min/max time formulas for Type I inputs and Type O expected outputs.

## [1.16.0] - 2026-12-15

### Added
- Support min and max bounds on CurrentTime and EnableTime ramps for scalar Type O expected values during build and reload.

## [1.15.2] - 2026-12-12

### Fixed
- Include Model Under Test in harness coverage and synchronize its in-memory coverage switch without saving the source model.

## [1.15.1] - 2026-12-12

### Fixed
- Synchronize Enable Coverage with the harness on toggle, harness generation, Build Test and Run Test. Verify and log the applied state.

## [1.15.0] - 2026-12-11

### Added
- Set absolute tolerance for floating-point output equality in Run Test settings and Test Assessment.

## [1.14.6] - 2026-12-10

### Fixed
- Capture model output ports directly and resolve referenced output sources and uniquely paired bus leaves.

## [1.14.5] - 2026-12-10

### Fixed
- Scope recorded waveforms to the Model Under Test block, match qualified bus paths, and preserve timetable simulation timestamps.

## [1.14.4] - 2026-12-10

### Fixed
- Read cursor values from the plotted staircase samples at output transitions.

## [1.14.3] - 2026-12-10

### Fixed
- Keep equal output waveforms green after the verification window closes.

## [1.14.2] - 2026-12-10

### Fixed
- Keep matching output steps green across transitions, final samples and long recordings.

## [1.14.1] - 2026-12-10

### Fixed
- Open output waveforms by signal name or Plot checkbox and match already-qualified Excel output paths.

## [1.14.0] - 2026-12-10

### Added
- Update testcase interfaces in the existing harness while preserving custom blocks and connected signals.

## [1.13.3] - 2026-12-10

### Fixed
- Show the Integration output verification verdict for each iteration alongside its overall Test Manager outcome.

## [1.13.2] - 2026-12-08

### Fixed
- Use timestamp-only ErrorLog filenames for saved operation errors.

## [1.13.1] - 2026-12-08

### Fixed
- Copy the source model fixed-point net slope setting into generated harnesses.

## [1.13.0] - 2026-12-08

### Added
- Keep the Simulink Testing window on top by default, with a toggle in the header.

## [1.12.0] - 2026-12-03

### Added
- Save detailed Build Harness, Load Testcase to Harness, and Reload Testcase errors in the project output folder.

## [1.11.0] - 2026-12-03

### Added
- Capture Run Test failures from Simulink diagnostics and save failed runs as UTF-8 text logs.

## [1.10.4] - 2026-12-03

### Fixed
- Include full exception causes and Test Manager diagnostics in operation logs.

## [1.10.3] - 2026-12-03

### Fixed
- Validate Excel and model-dependent testcase values before generating or replacing the harness.

## [1.10.2] - 2026-12-03

### Fixed
- Keep Build Log diagnostics column-shaped so they can display the original build error.

## [1.10.1] - 2026-12-03

### Fixed
- Keep Integration Test verification active until the next Excel time group.

## [1.10.0] - 2026-12-03

### Added
- Add an Integration Test tab for single-sample output checks at Excel checkpoints.

## [1.9.6] - 2026-12-03

### Fixed
- Speed up Data viewer waveform drawing and comparison.

## [1.9.5] - 2026-12-01

### Fixed
- Verify only outputs specified by the active testcase scenario.

## [1.9.3] - 2026-12-01

### Fixed
- Show nested MATLAB and Simulink error causes in build logs.

## [1.9.2] - 2026-12-01

### Fixed
- Save feedback input metadata on the Model Under Test block so Build Harness and MAT-only reload can access it.

## [1.9.1] - 2026-12-01

### Fixed
- Restore optional Excel cancellation defaults and diagnose mismatched harness functions.

## [1.9.0] - 2026-12-01

### Added
- Connect matching _inp model ports through Unit Delay feedback instead of Signal Editor.

## [1.8.0] - 2026-12-01

### Added
- Support >, < and != comparisons in expected output values.

## [1.7.0] - 2026-12-01

### Added
- Show elapsed harness build time in Setting and support cancellation at safe checkpoints in Setting and Run Test.

## [1.6.2] - 2026-11-30

### Changed
- Restore a single Test Manager `run(tc)` for all selected iterations with results shown after completion.
- Restore one combined Gen Report file for all selected testcase results.
- Keep existing Run Log formatting and application monitoring.

## [1.6.1] - 2026-11-30

### Fixed
- Fix MATLAB `Arrays have incompatible sizes for this operation` in Fast Restart multi-testcase log; concatenate character vectors using brackets.

## [1.6.0] - 2026-11-30

### Added
- Live active-testcase display and immediate PASS/FAIL log updates after each case finishes.
- Bold colored results inside the original scrollable Run Log.

### Changed
- Execute selected iterations as separate synchronous Test Manager calls, with corresponding impact on Fast Restart compile reuse.
- Generate one report per Test Manager run when multiple iterations are selected.

### Removed
- Separate Testcase results panel.

## [1.5.2] - 2026-11-30

### Fixed
- Hide verbose top-model status transitions from Run Log without changing live Status or compile monitoring.
- Highlight testcase names and PASS/FAIL with bold labels in a dedicated scrollable results strip.
- Omit redundant compiled-model-count and hierarchy-inventory summaries at the end of each Run Test.

## [1.5.1] - 2026-11-30

### Fixed
- Fix MATLAB Run Test timer errors by formatting `HH:MM:SS` label and Run Log messages with `sprintf` instead of adding character vectors.
- Cover timer updates, stop/cleanup, successful completion and exception logging.

## [1.5.0] - 2026-11-30

### Added
- A persistent bottom progress bar for testcase reload, harness build, Test Manager build/run, and report export. Completed stages advance the bar, with explicit error and cancellation status.
- Elapsed Run Test time formatted as `HH:MM:SS`, including final summary and error output.

### Changed
- Progress during synchronous `run(tc)` reports a running phase, not speculative iteration completion percentages.

## [1.4.2] - 2026-11-30

### Fixed
- Inventory all referenced models in the Run Test model hierarchy (all levels), with Model block paths.
- Show top-model status observations separately from a verified compiled-model count.

## [1.4.1] - 2026-11-28

### Fixed
- Remove the Run Test Log height control and rely on the Run Log textarea's vertical scrolling.
- Restore bordered cards for each imported testcase while retaining checkbox and Open Harness.

## [1.4.0] - 2026-11-28

### Added
- Run Test status monitor, elapsed seconds and per-iteration execution/init timing logs; best-effort compile model diagnostics.
- Log height slider to resize Settings and Run Log panels.

### Fixed
- Restored visible split between testcase list, Test Settings and Run Log.

## [1.3.0] - 2026-11-28

### Added
- Open Harness button for each imported testcase in Run Test, setting its matching Signal Editor scenario for manual debugging.


## [1.2.82] - 2026-11-28

### Fixed
- Simplify version rules into semantic.md and remove GitHub Actions workflow

## [1.2.81] - 2026-11-28

### Fixed
- Fix cursor slider position and Output drag-to-zoom gestures

## [1.2.80] - 2026-11-28

### Changed
- Adopted SemVer release rules and a single source of version truth (`VERSION`); the MATLAB harness generator reads it through `simulinkTestingVersion.m`.
- Added version bump helper, validation, and CI verification so future updates select MAJOR, MINOR or PATCH by compatibility impact.
- Replaced a hardcoded historical version in the Fast Restart regression test.

## [1.2.79] - 2026-11-28

### Added
- Drag-to-zoom selection modes and keyboard Fit shortcuts in Input and Output signal plots.

For historical details of versions 1.2.78 and earlier, consult `README.md` and Git history.
