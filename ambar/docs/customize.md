[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/customize.md)

# Make it yours

Open **Ambar Settings** from the gear, the launcher or **Super + ,**. Press **1–9** to jump to a section. Watch the bar while trying an accent, a clock format or new corners. **Ctrl + S** or **Save changes** commits the draft. **Esc**, **Cancel** or a click outside discards it. **Reset defaults** changes the draft until you save.

| Section | Controls |
| --- | --- |
| 1 · [Appearance](../media/settings.jpg) | Use the palette accent or choose Amber, Coral, Rose, Lilac, Sky or Mint. Adjust the shape and opacity of both side panels. |
| 2 · [Bar & clock](../media/clock.jpg) | 12 or 24 hours, seconds, username, memory, address with prefix and battery percentage. Some labels collapse on narrow screens. |
| 3 · [Notch](../media/notch.jpg) | Start page, track title and display time for volume and brightness feedback. Choosing Inbox opens the right panel. |
| 4 · [Motion & power](../media/motion.jpg) | Opening speed, wallpaper transitions, animated bars and a closed-bar refresh interval of 8, 15 or 30 seconds. |
| 5 · [Windows](#windows) | Window and workspace transitions, corner radius, border width and blur. |
| 6 · [Notifications](#notifications) | Default filter, panel slide, maximum visible popups, duration and message previews. |
| 7 · [Recording](#recording) | Frame rate, quality, encoder speed and file format. |
| 8 · [Palettes](palettes.md) | 64 complete color schemes in eight families, with an option to follow the wallpaper. |
| 9 · [Details](#details) | Change seven colors independently. |

Settings live in `~/.local/state/ambar/settings.json`. The [preferences reference](preferences.md) lists every value, unit and default from [the schema](../ambar/preferences.py). The installer keeps the default folder names when you use custom XDG locations. Settings are local to your account.

## Palettes

![Previewing Iris from the Violet family](../media/palettes.jpg)

Press **8** in Settings, choose a family and click any card. Only the bar and Settings change while you browse. Save to apply the palette to the desktop and supported applications. Choose **Follow wallpaper** to return to automatic colors. See the [full color library](palettes.md).

## Details

![Independent swatches for the seven UI elements](../media/details.jpg)

1. Press **Super + ,** and then **9**. Select a violet **Focused border** and a blue **Gradient end**. Choose the same swatch twice for a solid line.
2. Set **Inactive border** to a low-contrast gray. Under **Windows** set the width to 2 px. A width of zero hides both borders.
3. Choose **Workspace** to tint the selected number and **Launcher** for the Rofi selection and prompt. Enter six hex digits with or without `#`, e.g. `#C69AFF`. Use **Ctrl + A** to replace the entire field. Partial input is discarded when you leave the field.
4. Pick a **Clock** color and a **Notification title** color. This last control tints the app name on regular Mako popups. Urgent alerts keep their warning color.
5. Press **Ctrl + S**, focus a different tiled window and run `notify-send "Studio" "Mix ready"`. Changes to a saved palette keep explicit detail colors. Click **A** on a row and save to make it follow the palette again.

## Windows

![Window and workspace motion options](../media/windows.jpg)

**Glide** opens windows with a small zoom and closes them faster. **Spring** adds a short bounce. Workspace changes use **Slide** for horizontal movement, **Fade** for a crossfade or **Vertical** for a vertical slide. **Off** is available independently for each. Special workspaces slide vertically while workspace motion is enabled.

Adjust rounding from 0 to 22 px and borders from 0 to 3 px. Turning off blur leaves transparency in place. Saving window changes reloads Hyprland's configuration and may reset temporary layouts and gaps.

## Notifications

![Notification filter, motion, timeout and privacy options](../media/notifications.jpg)

Open on **All**, **Active** or **Recent** and pick **Off**, **Fast** or **Smooth** for the panel slide. Mako displays one to three compact borderless popups at the upper right. Normal alerts default to five seconds. Low and critical priorities have separate rules in the [Mako template](../ambar/preset/mako). **Show message body** affects both the panel and the popup template. It does not erase history.

## Recording

![Recording settings](../media/recording.jpg)

**15, 24, 30 or 60 fps** sets the requested frame rate for the next capture. Choose **Small**, **Balanced** or **High** for the size and detail tradeoff. **Fastest** uses the ultrafast x264 preset. The other presets spend more CPU time on compression. Choose **MKV** or **MP4**. **Voice notes** changes only the next microphone recording. Use **FLAC** for lossless audio or **Opus** for smaller files at 64 kb/s. Test a short clip with your intended player before recording a long session.

## Wallpapers

![Wallpaper selection with sampled palettes](../media/gallery.jpg)

Press **Super + Alt + P** and copy PNG, JPEG or WebP files into `~/Pictures/Wallpapers`. Subdirectories are included. Images above 42 megapixels are skipped. Reopen **Super + P**, type to filter, then press **Enter** to apply. **Super + Ctrl + P** restores Bridge.

Bridge, Dahlias, Ink and Crimson come with [tuned palettes](themes.md#bundled-palettes). For personal images, Ambar samples colors locally and caches previews. A fixed accent overrides the shell color only. Kitty, Rofi, Hyprlock, Mako, Dolphin, window borders and the included editor theme use the selected palette or the colors from your wallpaper.

For manual KDE import, see [Sunset](../themes/AmbarSunset.colors), [Rambla](../themes/AmbarRambla.colors) and [Tokyo Night](../themes/AmbarTokyoNight.colors). To change templates, edit the files under [preset](../ambar/preset). The generated `active` directory is replaced on wallpaper changes.

## Older laptops

Leave **Windows → Background blur** off and try **Glide** for windows and **Fade** for workspaces. Try **Motion & power → Status refresh → 15 s**, disable music animation and leave clock seconds off. For recording, try **24 fps**, **Fastest** and a smaller region. These are starting points. Actual performance depends on the display, CPU and applications.

## Keyboard and idle timing

The default keyboard layout is `us`. **Super + Shift + E** opens the installed Hyprland Lua file. Change `kb_layout` under `input` and use **Super + Ctrl + R** to reload. Verify the layout in Kitty before locking.

[Hypridle](../ambar/idle.conf) requests a lock after 600 seconds and switches the display off after 720 seconds. Adjust the installed `~/.config/ambar/idle.conf` and start a fresh session. Test **Super + X** and unlock with your account password.

[Desktop guide](desktop.md) · [Shortcuts](shortcuts.md) · [Home](../README.en.md)
