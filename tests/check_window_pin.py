"""Check that app pinning leaves native and report dialogs accessible."""
from pathlib import Path

source = (Path(__file__).resolve().parents[1] / "BusHarnessApp.m").read_text()
assert "if pinSupported, windowStyle = 'alwaysontop'; end" in source
assert "'Text', 'Always on top'" in source
assert "app.WindowStyle = 'alwaysontop';" in source
assert "restorePin = onCleanup(@applyWindowPin);" in source
assert " = uigetfile(" not in source and " = uiputfile(" not in source
assert "showFileDialog(@uigetfile" in source and "showFileDialog(@uiputfile" in source
report = source.split("function openReportDialog", 1)[1].split("function openTestManager", 1)[0]
assert report.index("suspendWindowPin()") < report.index("uifigure(") < report.index("uiwait(dlg)")
print("PASS: window pinned by default and temporarily unpinned for dialogs")
