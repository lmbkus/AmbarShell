[ambar](../README.en.md) / [Handbook](README.md) · [Español](es/sddm.md)

# SDDM with red flowers

![The greeter with a muted clock, username and dark password field](../media/login.jpg)

SDDM appears before a desktop session. **Super + X** uses Hyprlock inside an existing session. You can keep your current login method and skip this chapter. The user installer never writes to the system theme directory.

## 1. Check your session

Work from the extracted project directory with `install.sh` and `sddm/` visible. Keep a working console login available. Save open files before changing packages.

```bash
pwd
ls sddm/ambar
systemctl status display-manager.service --no-pager
ls /usr/share/wayland-sessions/
```

If another display manager is enabled, leave it alone while you preview the theme. If you currently log in from a console, an absent display manager unit is expected. Look for a Hyprland desktop entry. Fix a missing session before changing the login method.

## 2. Install and preview

On an up-to-date Arch system the following command installs the Qt 6 greeter, WebP support and font. Skip the package step if you already have them.

```bash
sudo pacman -S --needed sddm qt6-imageformats inter-font
sddm-greeter-qt6 --test-mode --theme "$PWD/sddm/ambar"
```

Run the preview as your regular user. Expect a red flower photo, a clock, a user selector and a dark **Password** field. Use the session picker at the bottom left. Test the keyboard with dummy text only, then close the preview with **Alt + F4**. A preview cannot test real authentication. If the panel is blank, the photo is missing or the terminal shows a QML error, leave the current theme active.

## 3. Install the theme

Both destination names must be free. The block below stops if it finds a previous copy. Keep any existing files and check their contents before proceeding. The theme directory contains a local copy of the image so the greeter can read it before your home is available.

```bash
(
  set -eu
  theme=/usr/share/sddm/themes/ambar
  config=/etc/sddm.conf.d/90-ambar.conf
  if sudo test -e "$theme" || sudo test -L "$theme" || sudo test -e "$config" || sudo test -L "$config"; then
    echo "An Ambar theme or selection file already exists."
    exit 1
  fi
  sudo install -d -m 755 "$theme" /etc/sddm.conf.d
  sudo install -m 644 sddm/ambar/{Main.qml,metadata.desktop,flowers.webp} "$theme/"
  printf '[Theme]\nCurrent=ambar\n' | sudo tee "$config" >/dev/null
)
```

Check the effective selections. A later configuration file or `/etc/sddm.conf` can override a drop-in. Review any conflicting `Current=` line before logging out.

```bash
grep -HsE '^\[Theme\]|^Current=' /etc/sddm.conf.d/*.conf /etc/sddm.conf
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/ambar
```

## 4. Start at the next boot

Already using SDDM? Save your work and reboot when ready. If you currently use a console and want a graphical login, first check that no other display manager owns the service. Enable SDDM once.

```bash
sudo systemctl enable sddm.service
```

Do not restart the running display manager from your desktop. That would end the session. At the next login, select your user or type the account name. Choose **Hyprland**, enter the password and press **Enter**. A rejected login clears the field. The two power controls require confirmation.

## 5. Restore the previous selection

If the greeter fails, press **Ctrl + Alt + F3**, log in at the console and disable only the selection file created above. Check the service log locally.

```bash
sudo mv -n /etc/sddm.conf.d/90-ambar.conf /etc/sddm.conf.d/90-ambar.conf.disabled
journalctl -b -u sddm.service --no-pager -n 50
```

If you enabled SDDM in step 4 and want the console back, run `sudo systemctl disable sddm.service`. Reboot after saving your work. User-level Ambar restores do not change this system setting. The inactive theme directory can stay in place.
