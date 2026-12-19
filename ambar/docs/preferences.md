[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/preferences.md)

# Preferences reference

Press **Super + ,** and use **1–9** to select a page. **Ctrl + S** saves the draft. **Esc** discards it. **Reset defaults** changes the draft first, so you can inspect the result before saving it.

Ambar stores the saved object in `${XDG_STATE_HOME:-$HOME/.local/state}/ambar/settings.json`. A fresh account can use the built-in defaults without a settings file. The tables use the names and types that [preferences.py](../ambar/preferences.py) accepts. Strings include quotes. Numbers and booleans do not. See the [visual guide](customize.md) for screenshots of the controls.

## 1 · Appearance

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `accent` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff8e7a"`, `"#f3a5d6"`, `"#baaffe"`, `"#8ac5ff"`, `"#82dbc3"` | Shell accent. In order, Palette, Amber, Coral, Rose, Lilac, Sky and Mint. |
| `shape` | `18` | `18`, `10`, `4` | Side panel radius in px. Round, Soft and Square. |
| `opacity` | `100` | `100`, `90`, `80` | Side panel background opacity in percent. |

## 2 · Bar and clock

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `hour12` | `false` | `false`, `true` | Use the 12-hour clock with AM/PM. |
| `seconds` | `false` | `false`, `true` | Show seconds in the clock. |
| `username` | `true` | `true`, `false` | Allow the username next to the skyline on wide screens. |
| `ram` | `true` | `true`, `false` | Allow a RAM label on wide screens. |
| `address` | `true` | `true`, `false` | Show local IPv4/CIDR on the bar when space permits. Super + U masks it in System too. |
| `battery` | `true` | `true`, `false` | Show the percentage beside the battery icon when known. |

## 3 · Notch

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `first` | `0` | `0`, `1`, `2`, `3`, `4` | Start page. 0 Overview, 1 Player, 2 Wallpapers, 3 System, 4 Inbox on the right. |
| `track` | `true` | `true`, `false` | Show the playing track in the closed notch. |
| `feedback` | `1350` | `1350`, `800`, `2200`, `0` | Indicator duration in ms. 0 disables brightness and volume feedback. |

## 4 · Motion and power

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `motion` | `360` | `360`, `220`, `520`, `0` | Notch transition duration in ms. 0 disables this transition. |
| `wallMotion` | `780` | `780`, `400`, `0` | Wallpaper reveal duration in ms. 0 switches immediately. |
| `pulse` | `true` | `true`, `false` | Animate the music bars during playback. |
| `poll` | `8` | `8`, `15`, `30` | Idle bar refresh interval in seconds. Overview, System and Inbox have their own timers. |

## 5 · Windows

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `windows` | `"glide"` | `"glide"`, `"spring"`, `"off"` | Entrance and exit motion for applications. |
| `spaces` | `"slide"` | `"slide"`, `"fade"`, `"vertical"`, `"off"` | Workspace transition style. Special workspaces use a vertical slide when enabled. |
| `corners` | `15` | `15`, `0`, `8`, `22` | Application corner radius in px. |
| `border` | `2` | `2`, `0`, `1`, `3` | Window border width in px. 0 hides the border. |
| `blur` | `false` | `false`, `true` | Enable one-pass compositor blur behind translucent surfaces. |

## 6 · Notifications

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `drawerFilter` | `0` | `0`, `1`, `2` | Initial Inbox filter. 0 All, 1 Active, 2 Recent. |
| `drawerSpeed` | `320` | `320`, `190`, `0` | Right panel base duration in ms. Opening uses 86% and closing 65%. 0 disables the slide. |
| `timeout` | `5000` | `5000`, `3000`, `8000` | Default normal-priority popup timeout in ms. An app may request another timeout. |
| `stack` | `2` | `2`, `1`, `3` | Maximum number of simultaneous Mako popups. |
| `preview` | `true` | `true`, `false` | Show message bodies in popups and the drawer. Titles remain visible. |

## 7 · Recording

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `fps` | `30` | `30`, `15`, `24`, `60` | Requested frames per second for the next video. |
| `quality` | `23` | `23`, `28`, `18` | x264 CRF. 23 Balanced, 28 Small, 18 High. Lower values retain more detail. |
| `encoder` | `"ultrafast"` | `"ultrafast"`, `"superfast"`, `"veryfast"` | x264 speed preset. Fastest, Faster and Fast, respectively. |
| `container` | `"mkv"` | `"mkv"`, `"mp4"` | Output file format. Both use H.264 video. |
| `voiceFormat` | `"flac"` | `"flac"`, `"opus"` | Mono 48 kHz microphone file. |

## 8 · Palettes

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `palette` | `"auto"` | `"auto"` or a [palette name](palettes.md#catalog) | Use automatic colors or keep a complete palette across wallpaper changes. |

## 9 · Details

Each field accepts any six-digit RGB color in `#RRGGBB` notation. The values below list the built-in swatches. The editor also accepts six digits without the hash and stores lowercase values including the hash. The first circle marked **A** returns one field to automatic.

| Key | Default | Allowed JSON values | Effect |
| --- | --- | --- | --- |
| `focused` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | First color of the active border. |
| `gradient` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | End of the active border gradient. |
| `unfocused` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Inactive window outline. |
| `popup` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | App label on normal notification popups. |
| `clockTint` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Clock in the collapsed notch. |
| `spaceTint` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Active workspace chip. |
| `launcherTint` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Rofi highlight and prompt. |

## Factory settings

This is the complete default object. Compare this with your own file when debugging a value that keeps resetting.

```json
{
  "palette": "auto",
  "accent": "auto",
  "shape": 18,
  "opacity": 100,
  "hour12": false,
  "seconds": false,
  "username": true,
  "ram": true,
  "address": true,
  "battery": true,
  "first": 0,
  "track": true,
  "feedback": 1350,
  "motion": 360,
  "wallMotion": 780,
  "pulse": true,
  "poll": 8,
  "windows": "glide",
  "spaces": "slide",
  "corners": 15,
  "border": 2,
  "blur": false,
  "drawerFilter": 0,
  "drawerSpeed": 320,
  "timeout": 5000,
  "stack": 2,
  "preview": true,
  "fps": 30,
  "quality": 23,
  "encoder": "ultrafast",
  "container": "mkv",
  "voiceFormat": "flac",
  "focused": "auto",
  "gradient": "auto",
  "unfocused": "auto",
  "popup": "auto",
  "clockTint": "auto",
  "spaceTint": "auto",
  "launcherTint": "auto"
}
```

## Validate a copy without applying it

Run from the repository root after saving at least once. Substitute a different file path for `"$settings"` to test a draft.

```bash
settings="${XDG_STATE_HOME:-$HOME/.local/state}/ambar/settings.json"
PYTHONPATH=ambar python3 -B - "$settings" <<'PY'
import json
import sys
from pathlib import Path
import preferences

data = json.loads(Path(sys.argv[1]).read_text())
preferences.validate(data, strict=True)
print("Settings OK")
PY
```

The strict writer requires exactly the listed keys and types. On load, missing or invalid values fall back individually and extra keys are ignored. If the file cannot be read or parsed, loading falls back to the defaults.

Use the UI to apply a change. It regenerates the necessary Hyprland and Mako files and requests reloads. Editing JSON by hand while Settings is open can leave the draft and the running applications out of sync. A wallpaper change rereads saved values before rendering the application templates.

**Separate controls.** IP masking, clipboard consent, the current wallpaper, temporary workspace layouts, bar visibility and Mako Quiet mode live outside this object. Resetting the settings draft leaves those choices alone.

[Storage map](privacy.md#storage-map) · [Generated themes](themes.md) · [Save flow](architecture.md#settings-and-theme-writes)
