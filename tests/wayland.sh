#!/usr/bin/env bash
set -euo pipefail
umask 077
ulimit -c 0
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
if [[ ${1:-} != --private-session ]]; then
    scratch=$(mktemp -d /tmp/aw.XXXXX)
    trap 'rm -rf -- "$scratch"' EXIT
    mkdir -p "$scratch"/{home,run,config}
    profiles=("$repo/fuentes")
    captures=""
    if [[ ${1:-} == --captures ]]; then
        [[ $# == 2 ]] || exit 2
        mkdir -p "$2"
        captures=$(realpath "$2")
        profiles=(--installer "$repo/Instalar.sh")
    elif [[ ${1:-} == --installer ]]; then
        [[ $# == 2 || $# == 3 ]] || { echo 'Usá --installer con la ruta del instalador y, si querés, una actualización.' >&2; exit 2; }
        profiles=(--installer "$(realpath "$2")")
        if [[ $# == 3 ]]; then profiles+=("$(realpath "$3")"); fi
    elif [[ -n ${1:-} ]]; then
        profiles=("$(realpath "$1")" "${profiles[@]}")
    fi
    env -i PATH="${AMBAR_TEST_PATH:-/usr/bin:/bin}" LANG=C.UTF-8 USER="$(id -un)" HOME="$scratch/home" \
        XDG_RUNTIME_DIR="$scratch/run" XDG_CONFIG_HOME="$scratch/config" XDG_STATE_HOME="$scratch/state" \
        XDG_DATA_HOME="$scratch/data" XDG_CACHE_HOME="$scratch/cache" \
        AMBAR_TEST_AUDIO="${AMBAR_TEST_AUDIO:-0}" AMBAR_TEST_MODE="${AMBAR_TEST_MODE:-1600x900}" \
        AMBAR_CAPTURES="$captures" \
        AMBAR_TEST_KEYS="${AMBAR_TEST_KEYS:-0}" \
        AMBAR_TEST_RECORDING="${AMBAR_TEST_RECORDING:-0}" \
        dbus-run-session -- bash "$repo/tests/wayland.sh" --private-session "${profiles[@]}"
    exit
fi
shift
[[ $XDG_RUNTIME_DIR == /tmp/aw.?????/run && $HOME == "${XDG_RUNTIME_DIR%/run}/home" ]]
cd "${XDG_RUNTIME_DIR%/run}"
children=()
cleanup() {
    for pid in "${children[@]}"; do kill "$pid" 2>/dev/null || true; done
}
trap cleanup EXIT
export QT_QPA_PLATFORMTHEME=kde QT_NO_XDG_DESKTOP_PORTAL=1 GSETTINGS_BACKEND=memory
[[ $AMBAR_TEST_MODE =~ ^([0-9]{3,5})x([0-9]{3,5})$ ]] || exit 2
width=${BASH_REMATCH[1]}
height=${BASH_REMATCH[2]}
test_monitor="hl.monitor({output=\"\",mode=\"${AMBAR_TEST_MODE}@60\",position=\"auto\",scale=1})"
if [[ ${1:-} == --installer ]]; then
    if [[ -n $AMBAR_CAPTURES ]]; then
        export LOGNAME=ambar
        mkdir -p "$XDG_STATE_HOME/ambar"
        touch "$XDG_STATE_HOME/ambar/private"
    fi
    bash "$2" --install
    hypr_config="$PWD/config/hypr/hyprland.lua"
    echo "$test_monitor" > "$PWD/config/hypr/ambar.local.lua"
else
    hypr_config="$PWD/minimal.lua"
    echo "$test_monitor" > "$hypr_config"
fi
kwin_wayland --virtual --width "$width" --height "$height" --socket test-parent --no-lockscreen \
    --no-global-shortcuts --no-kactivities >kwin.log 2>&1 &
children+=("$!")
for i in {1..60}; do [[ ! -S run/test-parent ]] || break; sleep 0.1; done
[[ -S run/test-parent ]] || { tail kwin.log; exit 1; }
export WAYLAND_DISPLAY=test-parent XDG_CURRENT_DESKTOP=Hyprland
start-hyprland -- -c "$hypr_config" >hypr.log 2>&1 &
children+=("$!")
for i in {1..100}; do
    display=$(find run -maxdepth 1 -type s -name 'wayland-*' -printf '%f\n' -quit)
    signature=$(find run/hypr -mindepth 1 -maxdepth 1 -type d -printf '%f\n' -quit 2>/dev/null || true)
    if [[ -n $display && -n $signature && -S run/hypr/$signature/.socket.sock ]]; then
        export WAYLAND_DISPLAY="$display" HYPRLAND_INSTANCE_SIGNATURE="$signature" QT_QPA_PLATFORM=wayland
        if hyprctl -j monitors 2>/dev/null | python3 -c '
import json,sys
data=json.load(sys.stdin)
assert any(str(m["width"])+"x"+str(m["height"]) == sys.argv[1] for m in data)
' "$AMBAR_TEST_MODE" 2>/dev/null; then break; fi
    fi
    sleep .15
done
hyprctl monitors | head -3
hyprctl monitors | grep -Fq "${AMBAR_TEST_MODE}@" || { tail hypr.log; exit 1; }
pipewire >pipewire.log 2>&1 &
children+=("$!")
mako >mako.log 2>&1 &
children+=("$!")
ipc() { timeout 5 quickshell -p "$shell" ipc call ambar "$@"; }
check_shell_log() {
    local log=$1
    if grep -Eq 'Quickshell has crashed|TypeError|ReferenceError|Binding loop|Failed to load configuration|Unable to assign' "$log"; then
        tail -25 "$log" >&2
        return 1
    fi
}
wait_for_shell() {
    local i
    for i in {1..60}; do
        if ipc health 2>/dev/null | grep -q ambar-panels; then return 0; fi
        sleep .15
    done
    echo 'Ambar no respondió después de cargar la configuración.' >&2
    return 1
}
wait_for_reload() {
    local log=$1 first=$2 label=$3 new_log i
    for i in {1..60}; do
        new_log=$(tail -n "+$first" "$log")
        if grep -q 'Failed to load configuration' <<< "$new_log"; then
            printf '%s\n' "$new_log" >&2
            return 1
        fi
        if grep -q 'Reloading configuration' <<< "$new_log" && grep -q 'Configuration Loaded' <<< "$new_log"; then
            wait_for_shell
            printf 'Recarga comprobada %s.\n' "$label"
            return
        fi
        sleep .1
    done
    printf 'No se confirmó la recarga %s.\n%s\n' "$label" "$new_log" >&2
    return 1
}
check_reload() {
    local file=$1 log=$2 mode=${3:-write} first replacement
    first=$(( $(wc -l < "$log") + 1 ))
    if [[ $mode == replace ]]; then
        replacement=$(mktemp "${file%/*}/.reload.XXXXXXXX")
        { cat "$file"; printf '\n'; } > "$replacement"
        mv -fT -- "$replacement" "$file"
        printf '\n' >> "$shell"
    else
        printf '\n' >> "$file"
    fi
    wait_for_reload "$log" "$first" "de ${file##*/} ($mode)"
}
count_drawers() {
    hyprctl -j layers | python3 -c '
import json, sys
layers = json.load(sys.stdin)
print(sum(surface["namespace"] == "ambar-notifications"
          for monitor in layers.values()
          for level in monitor["levels"].values()
          for surface in level))
'
}
start_virtual_audio() {
    local audio_config="$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d" i
    mkdir -p "$audio_config"
    cat > "$audio_config/90-virtual-recording.conf" <<'WP'
wireplumber.profiles = {
  main = {
    hardware.audio = disabled
    hardware.bluetooth = disabled
    hardware.video-capture = disabled
  }
}
WP
    GIO_USE_VFS=local wireplumber --profile main-systemwide >wireplumber.log 2>&1 &
    children+=("$!")
    pipewire-pulse >pipewire-pulse.log 2>&1 &
    children+=("$!")
    for i in {1..40}; do
        if pactl info >/dev/null 2>&1; then break; fi
        sleep .15
    done
    pactl load-module module-null-sink sink_name=ambar_test >/dev/null
    for i in {1..40}; do
        if [[ $(pactl get-default-sink) == ambar_test ]]; then break; fi
        pactl set-default-sink ambar_test 2>/dev/null || true
        sleep .15
    done
    [[ $(pactl get-default-sink) == ambar_test ]]
    ffmpeg -v error -f lavfi -i sine=frequency=600:duration=2 -y tone.wav
}
check_recording() {
    local area recorder_pid file i streams
    foot --app-id=foot /usr/bin/bash -c 'for i in {1..400}; do echo "Ambar capture $i"; sleep .05; done' >foot.log 2>&1 &
    children+=("$!")
    for area in "" "10,20 600x400"; do
        streams=$(pactl list short source-outputs)
        if [[ -z $area ]]; then
            timeout 20 python3 -B config/ambar/control.py record screen-audio >capture.log 2>&1 &
        else
            timeout 20 env PYTHONPATH="$XDG_CONFIG_HOME/ambar" python3 -B -c \
                'import recorder, sys; recorder.save(sys.argv[1], print, lambda: None)' "$area" >capture.log 2>&1 &
        fi
        recorder_pid=$!
        children+=("$recorder_pid")
        for i in {1..40}; do
            if [[ -p run/ambar/stop ]] || ! kill -0 "$recorder_pid" 2>/dev/null; then break; fi
            sleep .1
        done
        [[ -p run/ambar/stop ]] || { cat capture.log; cat state/ambar/recorder.log; return 1; }
        for i in {1..50}; do
            [[ $(pactl list short source-outputs) != "$streams" ]] && break
            sleep .1
        done
        if [[ $(pactl list short source-outputs) == "$streams" ]]; then
            echo 'La grabación no se conectó a la salida de prueba.' >&2
            cat capture.log state/ambar/recorder.log pipewire-pulse.log
            return 1
        fi
        paplay -d ambar_test tone.wav
        python3 -B config/ambar/control.py record-stop
        wait "$recorder_pid" || { cat capture.log state/ambar/recorder.log; return 1; }
        unset 'children[-1]'
        local output=("$HOME"/Videos/Recordings/*)
        [[ ${#output[@]} == 1 && -s ${output[0]} ]] || { cat capture.log; return 1; }
        file=${output[0]}
        ffprobe -v error -show_entries stream=codec_type,width,height -of json "$file" | python3 -c '
import json, sys
streams = json.load(sys.stdin)["streams"]
assert {stream["codec_type"] for stream in streams} == {"video", "audio"}
if sys.argv[1]:
    video = next(stream for stream in streams if stream["codec_type"] == "video")
    assert (video["width"], video["height"]) == (600, 400), video
' "$area"
        ffmpeg -hide_banner -i "$file" -vn -af volumedetect -f null - >volume.log 2>&1
        awk '/max_volume:/ { if ($(NF-1) ~ /^-?[0-9]+([.][0-9]+)?$/ && $(NF-1)+0 > -40) ok=1 } END { exit !ok }' volume.log ||
            { cat volume.log state/ambar/recorder.log; return 1; }
        mv -- "$file" "$PWD/recording-$recorder_pid.${file##*.}"
        echo "Grabación de ${area:-pantalla completa} con video y audio de prueba comprobada."
    done
}
if [[ ${1:-} == --installer ]]; then
    shell="$PWD/config/ambar/ui/shell.qml"
    log="$XDG_STATE_HOME/ambar/shell.log"
    finish_install_test() {
        local status=$?
        if (( status )) && [[ -f $log ]]; then tail -35 "$log" >&2; fi
        quickshell -p "$shell" kill >/dev/null 2>&1 || true
        cleanup
    }
    trap finish_install_test EXIT
    wait_for_shell
    if [[ -n $AMBAR_CAPTURES ]]; then
        source "$repo/tests/vistas.sh"
        capture_desktop
        check_shell_log "$log"
        exit
    fi
    if [[ -n ${3:-} ]]; then
        printf 's\n' | AMBAR_TEST_UPDATE="$3" script -qec 'bash "$AMBAR_TEST_UPDATE" --update' /dev/null
        test ! -e "$XDG_CONFIG_HOME/ambar/menu.bash"
        hyprctl reload | grep -q ok
        python3 -B "$XDG_CONFIG_HOME/ambar/control.py" restart
        wait_for_shell
        echo 'Arranque comprobado después de actualizar la entrega anterior.'
    fi
    hyprctl -j binds | python3 -c '
import json, sys
binds = json.load(sys.stdin)
keys = {row["description"]: row for row in binds}
required = {"Find an application", "Open Ambar Settings", "Show screen recording controls",
            "Toggle Notepad and Paint", "Toggle Activity"}
assert required <= keys.keys(), required - keys.keys()
launchers = [row for row in binds if row["description"] == "Find an application"]
assert len(launchers) == 1 and launchers[0]["key"].lower() == "r" and launchers[0]["modmask"] == 64
assert not any(row["key"].lower() in {"a", "f4", "f5", "y", "f7", "escape"} and row["modmask"] == 64 for row in binds)
assert not any(row["key"].lower() == "space" and row["modmask"] in (64,65) for row in binds)
assert "Toggle Keep Awake" not in keys
assert len(binds) == len(open("config/ambar/shortcuts.txt").read().splitlines())
print("Hyprland registró", len(binds), "atajos con la configuración instalada.")'
    grep -q 'Configuration Loaded' "$log"
    check_reload "$shell" "$log"
    check_reload "${shell%/*}/AmbarSpaces.qml" "$log"
    check_reload "${shell%/*}/AmbarStatus.qml" "$log" replace
    ipc settings
    sleep .36
    check_reload "$shell" "$log"
    check_reload "${shell%/*}/AmbarSpaces.qml" "$log" replace
    if [[ -f ${shell%/*}/WorkspaceAppMarker.qml ]]; then
        check_reload "${shell%/*}/WorkspaceAppMarker.qml" "$log"
    fi
    for page in settings settings launcher launcher 'side 1' 'side 1' 'side 2' 'side 2'; do
        ipc $page
        sleep .36
    done
    notify-send -a 'Prueba de Ambar' 'Notificación de prueba' 'Mensaje del escritorio aislado'
    makoctl list -j | grep -q 'Notificación de prueba'
    ipc toggle 4
    sleep .4
    [[ $(count_drawers) == 1 ]] || { echo 'Hyprland no encontró un único panel de notificaciones.' >&2; exit 1; }
    ipc toggle 4
    sleep .4
    [[ $(count_drawers) == 0 ]] || { echo 'El panel de notificaciones quedó abierto.' >&2; exit 1; }
    echo 'Notificación de prueba recibida. El panel único abrió y cerró.'
    if [[ $AMBAR_TEST_KEYS == 1 ]]; then
        source "$repo/tests/keys.sh"
        check_keys
    fi
    if [[ $AMBAR_TEST_RECORDING == 1 || $AMBAR_TEST_AUDIO == 1 ]]; then start_virtual_audio; fi
    if [[ $AMBAR_TEST_RECORDING == 1 ]]; then check_recording; fi
    if [[ $AMBAR_TEST_AUDIO == 1 ]]; then
        check_shell_log "$log"
        source "$repo/tests/audio.sh"
        check_audio
    fi
    check_shell_log "$log"
    echo "Arranque del escritorio instalado y paneles comprobados."
    exit
fi
for source in "$@"; do
    echo "Profile: $source"
    cp -R "$source/ambar" config/
    (cd config/ambar && python3 -B -c 'import theme; theme.change("reset")')
    shell="$PWD/config/ambar/ui/shell.qml"
    python3 - config/ambar/ui/Surface.qml <<'PY'
from pathlib import Path
import sys
file=Path(sys.argv[1])
instrument = """
    FrameAnimation {
        id: sampler
        running: desk.inMotion
        property var intervals: []
        onTriggered: if (frameTime > 0) intervals.push(frameTime * 1000)
        onRunningChanged: {
            if (running) intervals = [];
            else if (intervals.length > 1) console.log("INTERVALS",JSON.stringify(intervals.slice(1)));
        }
    }
    onWorkspaceAppsChanged: {
        for (const key of Object.keys(workspaceApps)) {
            const app = workspaceApps[key];
            if (app.name.toLowerCase() === "foot" && app.icon) console.log("ICON_READY",key);
        }
    }
"""
s=file.read_text()
file.write_text(s[:s.rindex("}")]+instrument+"}\n")
PY
    quickshell -p "$shell" -n >qs.log 2>&1 &
    qs=$!
    children+=("$qs")
    wait_for_shell || { tail -20 qs.log; exit 1; }
    foot --app-id=foot /usr/bin/sleep 90 >foot.log 2>&1 &
    terminal=$!
    children+=("$terminal")
    sleep .7
    hyprctl dispatch 'hl.dsp.window.move({workspace=2,follow=true})' | grep -q ok
    sleep .7
    for ws in 1 2; do
        grep -q "ICON_READY $ws" qs.log || { tail -15 qs.log; exit 1; }
    done
    echo "Foot · 1 → 2 OK"
    for panel in settings settings 'toggle 4' 'toggle 4' 'side 1' 'side 1' 'side 2' 'side 2'; do
        ipc $panel
        sleep .38
    done
    for panel in 'toggle 0' launcher 'toggle 2'; do
        echo "Panel $panel"
        start=$(wc -l <qs.log)
        for i in {1..6}; do ipc $panel; sleep .56; done
        tail -n "+$((start+1))" qs.log | python3 -c '
import json,sys,statistics
groups = [json.loads(line.split("INTERVALS ")[-1].split("]")[0]+"]") for line in sys.stdin if "INTERVALS " in line]
values = [v for group in groups for v in group]
if not values: raise SystemExit("Sin intervalos medidos")
print("secuencias=%d n=%d mediana=%.2f ms p95=%.2f ms >25ms=%d" % (len(groups),len(values),statistics.median(values),sorted(values)[int(.95*len(values))],sum(v>25 for v in values)))'
    done
    ipc health
    grep -Ei 'WARN|ERROR|Configuration Loaded|TypeError|ReferenceError' qs.log | head -15
    check_shell_log qs.log
    hyprctl dispatch 'hl.dsp.focus({workspace=1})' >/dev/null
    kill "$terminal" "$qs"
    wait "$qs" || true
    wait "$terminal" || true
    unset 'children[-1]' 'children[-1]'
    mv config/ambar "tested-$$-$RANDOM"
done
