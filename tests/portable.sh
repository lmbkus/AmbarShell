#!/usr/bin/env bash
set -euo pipefail
umask 077
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
testdir=$(mktemp -d)
trap 'rm -rf -- "$testdir"' EXIT
run="$testdir/Ambar.run"
zip="$testdir/Ambar.zip"
bash "$repo/scripts/portable.sh" "$run" "$zip"
bash "$repo/scripts/portable.sh" "$testdir/second.run" "$testdir/second.zip" >/dev/null
cmp "$run" "$testdir/second.run"
cmp "$zip" "$testdir/second.zip"
unzip -tq "$zip"
unzip -q "$zip" -d "$testdir"
package="$testdir/Ambar"
installer="$package/Instalar.sh"
bash "$installer" --verify
bash "$run" --verify
python3 - "$repo/fuentes" "$package" "$run" "$testdir/truncated.run" <<'PY'
from io import BytesIO
from pathlib import Path
import re
import sys
import tarfile

source, package, runner, truncated = map(Path, sys.argv[1:])
release = runner.read_bytes()
size = int(re.search(rb"tail -c '([0-9]+)'", release[:4096])[1])
with tarfile.open(fileobj=BytesIO(release[-size:]), mode="r:gz") as archive:
    tar_files = {p.name.removeprefix("./"): archive.extractfile(p).read()
                 for p in archive.getmembers() if p.isfile()}
zip_files = {p.relative_to(package).as_posix(): p.read_bytes()
             for p in package.rglob("*") if p.is_file()}
assert zip_files == tar_files
sources = {p.relative_to(source).as_posix() for p in source.rglob("*")
           if p.is_file() and "__pycache__" not in p.parts}
bundled = {p.removeprefix("fuentes/") for p in zip_files if p.startswith("fuentes/")}
assert sources == bundled, (sources - bundled, bundled - sources)
assert set((package / "portable/files.txt").read_text().splitlines()) == sources
truncated.write_bytes(release[:-32])
PY
if bash "$testdir/truncated.run" --verify; then
    echo 'La verificación aceptó un archivo incompleto.' >&2
    exit 1
fi
cp "$package/README.md" "$testdir/guide"
printf 'Archivo alterado\n' >> "$package/README.md"
if bash "$installer" --check; then
    echo 'El instalador aceptó archivos alterados.' >&2
    exit 1
fi
cp "$testdir/guide" "$package/README.md"

unset WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE KITTY_CONFIG_DIRECTORY DBUS_SESSION_BUS_ADDRESS
select_profile() {
    local dir="$testdir/$1"
    export HOME="$dir/home" XDG_CONFIG_HOME="$dir/config" XDG_STATE_HOME="$dir/state"
    export XDG_DATA_HOME="$dir/data" XDG_CACHE_HOME="$dir/cache" XDG_RUNTIME_DIR="$dir/run"
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
}
select_profile 'perfil vacío'
bash "$installer" --check
test ! -e "$XDG_CONFIG_HOME/ambar" && test ! -e "$XDG_STATE_HOME/ambar"
if [[ -f /etc/arch-release ]]; then
    mkdir "$testdir/bin"
    cat > "$testdir/bin/sudo" <<'MOCK'
#!/usr/bin/env bash
set -eu
printf '%s\n' "$@" > "$PACKAGE_LOG"
MOCK
    chmod 700 "$testdir/bin/sudo"
    PATH="$testdir/bin:$PATH" PACKAGE_LOG="$testdir/package.args" bash "$installer" --packages
    { printf '%s\n' pacman -Syu --needed; cat "$repo/portable/packages.txt"; } > "$testdir/package.expected"
    cmp "$testdir/package.expected" "$testdir/package.args"
else
    bash "$installer" --install
fi
installed="$XDG_CONFIG_HOME/ambar"
test -s "$installed/active/wallpaper.png"
[[ $(cat "$installed/active/source") == "$installed/fallen-angel.jpg" ]]
python3 - "$installed" <<'PYTHON'
import json
from pathlib import Path
import sys

root = Path(sys.argv[1])
palette = json.loads((root / "active/palette.json").read_text())
choices = json.loads((root / "preset/palettes.json").read_text())
assert palette == choices["Ash"]["colors"]
PYTHON
test -s "$installed/active/desktop.lua"
test -s "$installed/idle.conf"
test -s "$XDG_DATA_HOME/applications/ambar-settings.desktop"
cmp "$installed/ui/Surface.qml" "$repo/fuentes/ambar/ui/Surface.qml"
cmp "$installed/shortcuts.txt" "$repo/fuentes/ambar/shortcuts.txt"
bash "$run" --install | tee "$testdir/reinstall.log"
grep -Fq 'La edición limpia de Ambar ya está instalada.' "$testdir/reinstall.log"

mkdir -p "$HOME/Pictures/Wallpapers"
wall="$HOME/Pictures/Wallpapers/test.webp"
cp "$installed/dahlias.webp" "$wall"
(cd "$installed" && python3 -B -c 'import sys, theme; theme.change("choose", sys.argv[1])' "$wall")
printf '%s\n' '{"workspaceIndicator":"dot"}' > "$XDG_STATE_HOME/ambar/settings.json"
printf '%s\n' 'hl.config({input={kb_layout="es"}})' > "$XDG_CONFIG_HOME/hypr/ambar.local.lua"
printf '%s\n' 'true' > "$installed/menu.bash"
printf '\n' >> "$installed/ui/Surface.qml"
cp "$installed/ui/Surface.qml" "$testdir/local.qml"
sha256sum "$installed"/active/{wallpaper.png,source} "$XDG_STATE_HOME/ambar/settings.json" \
    "$XDG_CONFIG_HOME/hypr/ambar.local.lua" > "$testdir/keep"
export run
if bash "$run" --update < /dev/null; then
    echo 'La actualización omitió la confirmación.' >&2
    exit 1
fi
test -f "$installed/menu.bash"
printf 's\n' | script -qec 'bash "$run" --update' /dev/null | tee "$testdir/update.log"
sha256sum --quiet -c "$testdir/keep"
test ! -e "$installed/menu.bash"
test ! -e "$installed/active/rofi.rasi"
cmp "$installed/ui/Surface.qml" "$repo/fuentes/ambar/ui/Surface.qml"
backup=$(tr -d '\r' < "$testdir/update.log" | sed -n 's/^Respaldo: //p')
bash "$installer" --restore "$backup"
sha256sum --quiet -c "$testdir/keep"
cmp "$testdir/local.qml" "$installed/ui/Surface.qml"
test -f "$installed/menu.bash"
bash "$installer" --uninstall
test ! -e "$installed"
test ! -e "$XDG_CONFIG_HOME/hypr/hyprland.lua"
test ! -e "$XDG_DATA_HOME/applications/ambar-settings.desktop"
test -f "$XDG_STATE_HOME/ambar/settings.json"

select_profile 'perfil con dotfiles'
mkdir -p "$XDG_CONFIG_HOME"/{hypr,kitty,nvim}
printf '%s\n' 'hl.config({input={kb_layout="es"}})' > "$XDG_CONFIG_HOME/hypr/hyprland.lua"
printf '%s\n' 'export EDITOR=vim' > "$HOME/.bashrc"
printf '%s\n' 'font_size 15' > "$XDG_CONFIG_HOME/kitty/kitty.conf"
printf '%s\n' 'vim.opt.number = true' > "$XDG_CONFIG_HOME/nvim/init.lua"
printf '%s\n' 'hl.config({input={kb_layout="es"}})' > "$XDG_CONFIG_HOME/hypr/ambar.local.lua"
sha256sum "$HOME/.bashrc" "$XDG_CONFIG_HOME"/{hypr/hyprland.lua,hypr/ambar.local.lua,kitty/kitty.conf,nvim/init.lua} > "$testdir/before"
if bash "$run" --install < /dev/null; then
    echo 'Una instalación que reemplaza Hyprland omitió la confirmación.' >&2
    exit 1
fi
sha256sum --quiet -c "$testdir/before"
mkdir "$testdir/fail"
cat > "$testdir/fail/Hyprland" <<'MOCK'
#!/usr/bin/env bash
set -eu
if [[ $1 == --verify-config && ${3:-} == "$AMBAR_FAIL_TARGET" ]]; then
    echo 'Simulated Hyprland validation failure' >&2
    exit 1
fi
exec "$AMBAR_HYPRLAND_REAL" "$@"
MOCK
chmod 700 "$testdir/fail/Hyprland"
export AMBAR_HYPRLAND_REAL=$(command -v Hyprland)
export AMBAR_FAIL_TARGET="$XDG_CONFIG_HOME/hypr/hyprland.lua"
if printf 's\n' | PATH="$testdir/fail:$PATH" script -qec 'bash "$run" --install' /dev/null; then
    echo 'La instalación aceptó una configuración inválida.' >&2
    exit 1
fi
sha256sum --quiet -c "$testdir/before"
test ! -e "$XDG_CONFIG_HOME/ambar"
printf 's\n' | script -qec 'bash "$run" --install' /dev/null
grep -Fq -- 'vim.opt.number = true' "$XDG_CONFIG_HOME/nvim/init.lua"
grep -Fq -- 'font_size 15' "$XDG_CONFIG_HOME/kitty/kitty.conf"
bash "$run" --uninstall
sha256sum --quiet -c "$testdir/before"
test ! -e "$XDG_CONFIG_HOME/ambar"

select_profile 'perfil migrado'
bash "$installer" --install
installed="$XDG_CONFIG_HOME/ambar"
printf '%s\n' "$testdir/other/state/ambar/snapshot" > "$installed/install-backup"
printf '\n' >> "$installed/ui/Surface.qml"
cp "$installed/ui/Surface.qml" "$testdir/migrado.qml"
printf 's\n' | script -qec 'bash "$run" --update' /dev/null
cmp "$installed/ui/Surface.qml" "$repo/fuentes/ambar/ui/Surface.qml"
[[ $(cat "$installed/install-backup") == "$XDG_STATE_HOME/ambar/"* ]]
bash "$installer" --uninstall
cmp "$testdir/migrado.qml" "$installed/ui/Surface.qml"

select_profile 'perfil con enlace en Ambar'
mkdir -p "$XDG_CONFIG_HOME" "$HOME/other"
ln -s "$HOME/other" "$XDG_CONFIG_HOME/ambar"
if bash "$run" --install; then
    echo 'La instalación aceptó un enlace en el directorio de Ambar.' >&2
    exit 1
fi
test -L "$XDG_CONFIG_HOME/ambar"

select_profile 'perfil con rutas XDG superpuestas'
if XDG_STATE_HOME="$XDG_CONFIG_HOME" bash "$run" --install; then
    echo 'La instalación aceptó superponer la configuración y el respaldo.' >&2
    exit 1
fi
test ! -e "$XDG_CONFIG_HOME/ambar"
echo 'ZIP completo, instalación, actualización y restauración verificadas.'
