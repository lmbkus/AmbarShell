#!/usr/bin/env bash
set -euo pipefail
umask 077
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
src=$(realpath "${1:-"$repo/fuentes"}")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state"
export XDG_CACHE_HOME="$tmp/cache" XDG_RUNTIME_DIR="$tmp/run" XDG_DATA_HOME="$tmp/data"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1
export QT_QPA_PLATFORMTHEME=generic QT_QUICK_CONTROLS_STYLE=Basic QT_NO_XDG_DESKTOP_PORTAL=1 GSETTINGS_BACKEND=memory
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE QT_STYLE_OVERRIDE DBUS_SESSION_BUS_ADDRESS
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME"/{hypr,ambar/{active,ui,locker}}
work=$XDG_CONFIG_HOME
cp "$src/hypr/hyprland.lua" "$work/hypr/"
cp "$src/ambar/shortcuts.txt" "$work/ambar/"
cp "$src"/ambar/*.{py,bash} "$work/ambar/"
cp -R "$src/ambar/preset" "$work/ambar/"
cp "$src/ambar/bridge.webp" "$work/ambar/"
cp "$src"/ambar/ui/*.{qml,js} "$work/ambar/ui/"
cp -R "$src/ambar/ui/fonts" "$work/ambar/ui/"
cp "$src/ambar/locker/shell.qml" "$work/ambar/locker/"
printf 'return {tiling="grid"}\n' > "$work/ambar/active/desktop.lua"
printf 'return {amber="rgb(80ddcc)",ember="rgb(77aacc)",line="rgb(303040)"}\n' > "$work/ambar/active/colors.lua"
for f in "$work"/ambar/*.bash "$repo"/{Instalar.sh,portable/*.sh,scripts/*.sh,tests/*.sh}; do bash -n "$f"; done
python3 -m compileall -q "$work/ambar"
for f in "$work/hypr/hyprland.lua" "$src"/ambar/*.lua "$repo"/tests/design/layout.lua; do luac -p "$f"; done
if command -v Hyprland >/dev/null; then
    if ! timeout 10 Hyprland --verify-config -c "$work/hypr/hyprland.lua" > "$tmp/hypr.log" 2>&1; then
        cat "$tmp/hypr.log" >&2
        exit 1
    fi
    echo "Hyprland aceptó la configuración."
fi
lua "$repo/tests/design/layout.lua" "$work/hypr/hyprland.lua"
lua "$repo/tests/design/layout.lua" "$work/hypr/hyprland.lua" --shortcuts > "$tmp/shortcuts.txt"
diff -u "$work/ambar/shortcuts.txt" "$tmp/shortcuts.txt"
for f in "$repo"/tests/design/*_test.py; do python3 -B "$f" "$work/ambar"; done
cd "$work/ambar/ui"
qt=${QT6_BIN:-}
if [[ -z $qt ]]; then
    for dir in /usr/lib/qt6/bin /usr/lib64/qt6/bin /usr/lib/qt6/libexec /usr/libexec/qt6 /usr/bin; do
        if [[ -x $dir/qmlformat && -x $dir/qmllint && -x $dir/qmltestrunner ]]; then
            qt=$dir
            break
        fi
    done
fi
[[ -n $qt ]] || { echo 'Faltan las herramientas de Qt 6. Indicá su directorio con QT6_BIN.' >&2; exit 1; }
components=()
for f in *.qml ../locker/shell.qml "$src"/sddm/ambar/Main.qml; do
    "$qt/qmlformat" "$f" >/dev/null
    case "$f" in
        */*|shell.qml|EdgeLevels.qml|EdgeWindow.qml|LiveWall.qml|SoftwareWall.qml) ;;
        *) components+=("$f") ;;
    esac
done
"$qt/qmllint" -W 0 "${components[@]}"
echo "Componentes verificados con qmllint: ${#components[@]}"
cp "$repo"/tests/design/tst_*.qml .
timeout 60 "$qt/qmltestrunner" -input "$PWD" 2>&1 | tee "$tmp/results"
if grep -Eq '^(QWARN|QFATAL|QSYSTEM)' "$tmp/results"; then
    echo 'Se detectaron advertencias de QML.' >&2
    exit 1
fi
echo "Pruebas de diseño superadas."
