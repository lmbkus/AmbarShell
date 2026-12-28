#!/usr/bin/env bash
[[ ${XDG_RUNTIME_DIR:-} == /tmp/aw.?????/run && $PWD == "${XDG_RUNTIME_DIR%/run}" ]] || exit 2

wait_for_analyzer() {
    local state=$1 i
    for i in {1..40}; do
        if [[ $(ipc spectrum 2>/dev/null || true) == "$state" ]]; then return 0; fi
        sleep .12
    done
    tail -12 media.log
    tail -15 "$log"
    echo "CAVA no alcanzó el estado $state." >&2
    return 1
}

play_and_measure() {
    local sink=$1 first
    first=$(wc -l < "$log")
    paplay -d "$sink" tone.wav
    sleep .3
    python3 - "$log" "$first" <<'PY'
from pathlib import Path
import re
import sys

lines = Path(sys.argv[1]).read_text().splitlines()[int(sys.argv[2]):]
heights = [float(m[1]) for line in lines
           if (m := re.search(r"BAND_HEIGHT ([0-9.]+)", line))]
assert len(set(heights)) >= 3 and max(heights) > 5, (heights[:10], lines[-4:])
print("Notch · alturas distintas durante el tono de prueba:", len(set(heights)))
PY
}

check_audio() {
    local player
    echo '{"widgetLayout":{},"pulse":false,"track":true}' > "$XDG_STATE_HOME/ambar/settings.json"
    sed -i '/objectName: "notchBand" + index/a\                            onHeightChanged: if (visible) console.log("BAND_HEIGHT", height)' config/ambar/ui/Surface.qml
    python3 -B config/ambar/control.py restart
    wait_for_shell
    wait_for_analyzer off
    python3 -B "$repo/tests/media.py" >media.log 2>&1 &
    player=$!
    children+=("$player")
    wait_for_analyzer ready
    play_and_measure ambar_test
    playerctl -p AmbarTest play-pause
    wait_for_analyzer off
    playerctl -p AmbarTest play-pause
    wait_for_analyzer ready
    ipc bar
    wait_for_analyzer off
    ipc bar
    wait_for_analyzer ready
    ipc resting true
    wait_for_analyzer off
    ipc resting false
    wait_for_analyzer ready
    pactl load-module module-null-sink sink_name=ambar_second >/dev/null
    pactl set-default-sink ambar_second
    sleep .75
    wait_for_analyzer ready
    play_and_measure ambar_second
    kill "$player"
    wait "$player" || true
    unset 'children[-1]'
    wait_for_analyzer off
    echo "CAVA · reproducción, pausa, barra, reposo y cambio de salida comprobados."
}
