#!/usr/bin/env bash
[[ ${XDG_RUNTIME_DIR:-} == /tmp/aw.?????/run && $PWD == "${XDG_RUNTIME_DIR%/run}" ]] || exit 2
[[ $WAYLAND_DISPLAY == wayland-* && -S run/$WAYLAND_DISPLAY ]] || exit 2

capture() {
    sleep 1
    grim -t jpeg -q 95 "$AMBAR_CAPTURES/$1.jpg"
    test -s "$AMBAR_CAPTURES/$1.jpg"
}

capture_desktop() {
    start_virtual_audio
    sleep 1
    ffmpeg -v error -f lavfi -i 'anoisesrc=color=pink:duration=2:seed=23' spectrum.wav
    paplay -d ambar_test spectrum.wav &
    local sound=$!
    capture escritorio
    wait "$sound"
    ipc toggle 0
    capture notch
    ipc toggle 0
    sleep .45
    ipc settings
    capture ajustes
    ipc settings
    sleep .45
    ipc launcher
    capture lanzador
    ipc launcher
    sleep .45
    ipc side 1
    capture lateral
    ipc side 1
    sleep .45
    ipc toggle 2
    capture fondos
    ipc toggle 2
    sleep .45
    notify-send -a Ambar -t 60000 'Ambar Shell' 'Hyprland · Quickshell'
    ipc toggle 4
    capture notificaciones
    ipc toggle 4
    sleep .45
}
