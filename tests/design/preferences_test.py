import sys

sys.path.insert(0, sys.argv[1])
import preferences

legacy_style = {"digital": {"color": "#CA9375", "opacity": 30, "family": "Inter"}}
legacy = preferences.validate({"widgetStyles": legacy_style})
assert legacy["widgetStyles"] == legacy_style
assert legacy["widgetGradient"] == 18
assert legacy["widgetShadow"] == 20

legacy.update(
    widgetStyles={"digital": {**legacy_style["digital"], "surface": "#242c45", "stacked": True}},
    widgetGradient=36,
    widgetShadow=0,
)
preferences.save(legacy)
assert preferences.load() == legacy

for invalid in (
    {"digital": {"surface": "orange"}},
    {"unknown": {"surface": "#242c45"}},
    {"music": {"stacked": True}},
    {"digital": {"stacked": "true"}},
):
    try:
        preferences.validate({**legacy, "widgetStyles": invalid}, strict=True)
    except ValueError:
        pass
    else:
        raise AssertionError(f"Accepted invalid widget styles: {invalid}")

import json
from pathlib import Path
from unittest.mock import patch

import desktools

(Path(sys.argv[1]) / "ui/TestSchema.js").write_text(
    ".pragma library\nvar defaults = " + json.dumps(preferences.DEFAULTS)
    + ";\nvar options = " + json.dumps(preferences.OPTIONS) + ";\n"
)
for key, values in preferences.OPTIONS.items():
    for value in values:
        candidate = {**preferences.DEFAULTS, key:value}
        assert preferences.validate(candidate, True)[key] == value, (key,value)

for key, value in [("workspaceIcons",1),("workspaceIndicator",""),("notchApp","false")]:
    try:
        preferences.validate({**legacy, key:value}, True)
    except ValueError:
        pass
    else:
        raise AssertionError(key)
old = preferences.validate({"stack":3,"widgetLayout":{"clock":[320,120,100]}})
initial = preferences.validate({})
assert set(initial["widgetLayout"]) == {"digital", "month", "cava"}
assert initial["palette"] == "Ash" and initial["widgetStyles"]["digital"]["stacked"]
assert preferences.validate(initial, True) == initial
assert preferences.validate({"widgetLayout": {}})["widgetLayout"] == {}
assert old["workspaceIcons"] and old["workspaceIndicator"] == "frame" and old["notchApp"]
assert old["widgetLayout"] == {"digital":[320,120,100]}
for clock in ("digital", "analog"):
    migrated = preferences.validate({"widgetLayout": {"clock":[320,120,100], clock:[20,40,125]}})
    assert migrated["widgetLayout"] == {clock:[20,40,125]}
assert old["stack"] == 3
for style in ("frame","line","pill","dot"):
    old.update(workspaceIcons=False, workspaceIndicator=style)
    preferences.save(old)
    assert preferences.load() == old
with patch.object(desktools,"visible_pids",return_value={1}), patch.object(desktools.os,"pidfd_open") as pid:
    desktools.previous = {"1-100": (0,0)}
    desktools.end_selected(["1-100"], True)
    pid.assert_not_called()
print("Preferencias verificadas:",len(preferences.OPTIONS))
