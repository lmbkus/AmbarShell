[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/tiling.md)

# Tiling and workspaces

For a layout like Qtile's MonadTall, use **Master**. One tile owns the left side and the others share a vertical stack on the right. Hyprland calculates the sizes from the usable display area. The shell reserves 46 logical pixels at the top while the bar is visible. Opening the notch leaves that reservation unchanged.

## Try it at 1600 × 900

Pick an empty numbered workspace. Check the layout label in the bar. If needed, press **Super + Tab** until it reads **Master**. Open a new Kitty with **Super + Enter** for each row.

| Terminals open | Left side | Right side |
| --- | --- | --- |
| 1 | The terminal fills the available width | No empty column |
| 2 | First terminal | Second terminal |
| 3 | First terminal | Two tiles stacked vertically |
| 4 | First terminal | Three tiles stacked vertically |

The starting ratio is 50/50. Screen scale, gaps, borders, application size limits and other panels affect the final dimensions. The same rule works at other resolutions. The monitor rule requests the preferred mode, automatic placement and scale 1. It does not force a 1600 × 900 mode.

1. Focus a tile on the right and press **Super + Shift + Enter** to swap it with the main tile.
2. Hold **Super + Ctrl** and press **H** or **L** to adjust width. **J** or **K** adjusts height where the layout allows it. Each repeat requests a 36 px step.
3. Press **Super + N** to restore the main split. **Super + G** cycles inner/outer gaps through 5/11, 8/18 and 0/0 on this workspace.
4. Drag a border to resize, or hold **Super** and drag with the right mouse button. Use the left mouse button with **Super** to move a window.

## Choose a layout

**Super + Tab** cycles forward. **Super + Shift + Tab** cycles backward. Click the layout label for the forward action. A workspace keeps its own temporary layout and gaps. A config reload or a new session can clear those choices.

| Layout | Placement | Super + Shift + Enter | Super + N |
| --- | --- | --- | --- |
| Master | Main tile left, stack right | Swap with the main tile | Set the main fraction to 0.50 |
| Dwindle | Recursive splits | Change the split direction | Set the split ratio to 1 |
| Monocle | One tiled window fills the available area at a time | No layout action | No layout action |

Use **Super + Space** or **Super + Shift + Space** to cycle focus. If you expected several visible tiles, check for Monocle, maximization or fullscreen before changing rules.

## Recover a floating window

Focus a regular window and press **Super + Ctrl + T**. This selects Master on its workspace, clears fullscreen or maximization, unpins and tiles that window. Repeating it leaves the window tiled. Other floating windows keep their state. Repeat for each one you want in the grid.

**Super + T** toggles floating. **Super + C** floats and centers a tile or returns a floating window to the grid. **Super + V** pins a floating window. **Super + Ctrl + M** toggles maximization and **Super + F** toggles fullscreen.

The rule `ambar-tiled-terminals` matches non-modal `kitty`, `foot` and `footclient` windows and suppresses their maximize requests. Modal dialogs are excluded from the automatic rule. A terminal opened with another class can behave differently.

| Deliberately floating tool | Shortcut | Window class |
| --- | --- | --- |
| Drop-down terminal | Super + Z | `ambar-shell` |
| Notes in Neovim | Super + F2 | `ambar-notes` |
| btop | Super + F3 | `ambar-stats` |

These tools use centered special workspaces at 76% of monitor width and 67% of height. Use the same shortcut to hide or reveal each tool. The recovery shortcut skips those classes and special workspaces.

## Organize a project

- **Super + 1–9** selects a workspace. Add **Shift** to move and follow the focused window, or **Alt** to send it and stay.
- **Super + Left / Right** wraps through numbers 1–9. Add **Shift** to bring the focused window. Add **Ctrl** to visit occupied workspaces. A three-finger horizontal swipe also changes workspace.
- **Super + Grave** returns to the previous workspace. **Super + M** parks a window out of the way. **Super + Shift + M** retrieves one on the current workspace.
- **Super + F5** opens Neovim and Kitty in a project directory. On an empty Master workspace the editor launches first, so it usually gets the left side.

## Inspect a troublesome window

Run this in Kitty, then focus the affected window during the three-second delay. Read the report back in Kitty.

```bash
sleep 3
hyprctl -j activewindow | python3 -c '
import json, sys
w = json.load(sys.stdin)
for key in ("class", "floating", "pinned", "fullscreen", "at", "size"):
    print(key, w.get(key))
print("workspace", w.get("workspace", {}).get("id"))
'
```

This selects geometry and state without printing the window title. Check `hyprctl configerrors` and compare the installed `hyprland.lua` with [the source](../hyprland.lua). If the report shows a tiled window yet other tiles remain covered, record the opening order and the active layout. Include the scale and any custom rules in a bug report.

[Shortcuts](shortcuts.md) · [Window motion](customize.md#windows) · [Troubleshooting](troubleshooting.md)
