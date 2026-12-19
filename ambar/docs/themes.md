[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/themes.md)

# Wallpapers and colors

## Add a wallpaper

1. Press **Super + Alt + P** to open `~/Pictures/Wallpapers`. Copy a PNG, JPEG or WebP image there. Subfolders work.
2. Open **Super + P**. Type part of a filename. The gallery filters labels without regard to case. **Backspace** removes a character, the arrows select a card and **Enter** applies it.
3. Look at the border and open a new Kitty window. If the notch keeps a fixed color, choose **Settings → Appearance → Auto** to follow the wallpaper.
4. Press **Super + [** or **Super + ]** to step through the library. **Super + Shift + P** picks a different image at random. **Super + Ctrl + P** returns to Bridge.

The gallery puts the four bundled backgrounds first, then personal images ordered by path. The loader skips unreadable cards and rejects images larger than 42 megapixels. It fits large images within 3200 × 2400 and applies EXIF orientation. The display crops to fill the screen, so give important details some space at the edges.

## Choosing a color source

Open [Palettes](palettes.md) with **Super + ,** followed by **8**. Choose from 64 fixed palettes or use **Follow wallpaper**. The latter is the default. A change to the color scheme leaves the wallpaper untouched.

## Bundled palettes

| Background | Gallery | Color data |
| --- | --- | --- |
| Bridge | [![bridge](../ambar/bridge.webp)](../ambar/bridge.webp) | [Palette](../ambar/preset/bridge.json) |
| Dahlias | [![dahlias](../ambar/dahlias.webp)](../ambar/dahlias.webp) | [Palette](../ambar/preset/dahlias.json) |
| Ink | [![ink](../ambar/ink.webp)](../ambar/ink.webp) | [Palette](../ambar/preset/ink.json) |
| Crimson | [![crimson](../ambar/crimson.webp)](../ambar/crimson.webp) | [Palette](../ambar/preset/crimson.json) |

Bridge is the default. Sunset remains a selectable color palette. The [login screen](sddm.md) uses a separate copy of Dahlias, so a wallpaper change never affects the login screen. Tokyo Night and Rambla are still available as color schemes.

Each built-in image has a tuned palette. A personal image gets a local 96 × 54 color sample. [theme.py](../ambar/theme.py) groups hues into 36 bins, gives more weight to colorful, well-lit pixels and looks for a contrasting secondary hue. A mostly gray image gets a cooler, lower-saturation palette. Status colors remain easy to distinguish from the wallpaper accent.

The gallery caches a 420 × 350 thumbnail and color data for each file. The cache key uses the path, size and modification time. If you edit a built-in palette without changing the corresponding image, its cached card can stay stale. To regenerate cards, close the gallery, move the `cards` directory in [the cache](privacy.md#storage-map) aside and reopen the gallery.

## Color roles

Use six-digit RGB strings with a leading `#`. The table describes the template reference colors in [palette.json](../ambar/preset/palette.json). The names are shared across palettes, even when the primary color is blue.

| Key | Sunset | Purpose |
| --- | --- | --- |
| `bg` | `#191615` | Main background and text on bright selections |
| `panel` | `#312823` | Raised controls and secondary backgrounds |
| `line` | `#514039` | Separators and inactive borders |
| `fg` | `#ffedd5` | Primary text |
| `soft` | `#edcfaf` | Secondary text |
| `dim` | `#ae9380` | Captions and inactive labels |
| `amber` | `#ffb460` | Main accent, focus and selection |
| `ember` | `#ff895c` | Second accent and gradient endpoint |
| `peach` | `#ffd79b` | Highlights and links |
| `green` | `#bdd296` | Positive status |
| `gold` | `#f6ad5f` | Neutral status |
| `coral` | `#ff7862` | Warnings and critical status |
| `muted` | `#786053` | Inactive details |

A fixed accent overrides the shell's primary accent. Application templates and compositor borders use the selected palette. This lets you keep a familiar focus color in the bar as backgrounds change.

## Application templates

Work on a source copy. Files inside the installed `active` directory are generated and can disappear on the next change.

| Source | Generated file or effect |
| --- | --- |
| [Kitty](../ambar/preset/kitty.conf) | `active/kitty.conf`, loaded by [the terminal include](../ambar/kitty.conf) |
| [Rofi launcher](../ambar/preset/rofi.rasi) and [picker](../ambar/preset/picker.rasi) | Application launcher and focused selection dialogs |
| [Mako](../ambar/preset/mako) | `active/mako`, including body visibility, timeout and stack size |
| [Hyprlock](../ambar/preset/lock.conf) | `active/lock.conf` with the current wallpaper path |
| [Editor](../ambar/preset/sunset.vim) | `active/sunset.vim`, sourced by the editor hook |
| [Theme generator](../ambar/theme.py) | `colors.lua`, `desktop.lua`, `palette.json`, `wall-colors.json`, `source`, `wallpaper.png`, `fastfetch.jsonc`, KDE defaults and `share/color-schemes/Ambar.colors` |

For manual KDE import the repository contains [Ambar Sunset](../themes/AmbarSunset.colors), [Ambar Tokyo Night](../themes/AmbarTokyoNight.colors) and [Ambar Rambla](../themes/AmbarRambla.colors). These are standalone files. Editing one leaves the generated Dolphin theme unchanged.

## Try a template change

To change a notification background in a development copy, start in `ambar/preset/mako`. The pattern `#@bg@f7` uses the background RGB plus an alpha byte. Try `#@panel@f7`. The generator substitutes the six digits for the token. Retain `@timeout@`, `@stack@` and `@body@` so Settings keeps working.

Install the test copy in a disposable account. Switch through the four bundled backgrounds and one personal image. Send a sample alert. Check the title and body with previews on and off. Verify that text is readable on every background. [Run the test plan](testing.md) before committing a template change.

[Settings](customize.md) · [Preference values](preferences.md) · [Theme generation](architecture.md#settings-and-theme-writes)
