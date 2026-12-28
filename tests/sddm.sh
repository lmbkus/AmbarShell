#!/usr/bin/env bash
set -euo pipefail
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/run" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME=generic
export QT_FORCE_STDERR_LOGGING=1
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS QT_STYLE_OVERRIDE
mkdir -p -m700 "$HOME" "$XDG_RUNTIME_DIR"
python3 -B "$repo/tests/sddm/install_test.py"
python3 - "$repo/portable/sddm.py" "$tmp/ambar" <<'PY'
from pathlib import Path
import runpy
import sys

module = runpy.run_path(sys.argv[1])
module["write_theme"](Path(sys.argv[2]), module["theme_files"]())
PY
cd "$tmp/ambar"
cp "$repo/tests/sddm/tst_SignIn.qml" .
timeout 25 "${QT6_BIN:-/usr/lib/qt6/bin}/qmltestrunner" -input tst_SignIn.qml 2>&1 | tee "$tmp/qt.log"
if grep -Eq '^QWARN|^QFATAL|\.qml:[0-9]+' "$tmp/qt.log"; then exit 1; fi
rm tst_SignIn.qml
if [[ -n ${AMBAR_SDDM_PREVIEW:-} ]]; then cp SDDM.png "$AMBAR_SDDM_PREVIEW"; fi
rm SDDM.png

status=0
timeout 5 sddm-greeter-qt6 --test-mode --theme "$PWD" > "$tmp/greeter.log" 2>&1 || status=$?
cat "$tmp/greeter.log"
[[ $status == 124 ]]
grep -Eq 'Loading.*Main.qml' "$tmp/greeter.log"
if grep -Ei 'failed to (load|create)|Main.qml:[0-9]+|QQmlApplicationEngine' "$tmp/greeter.log"; then exit 1; fi
