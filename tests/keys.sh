#!/usr/bin/env bash
[[ ${XDG_RUNTIME_DIR:-} == /tmp/aw.?????/run && $PWD == "${XDG_RUNTIME_DIR%/run}" ]] || exit 2
[[ $WAYLAND_DISPLAY == wayland-* && -S run/$WAYLAND_DISPLAY ]] || exit 2

active_field() {
    hyprctl -j "$1" | python3 -c 'import json, sys; print(json.load(sys.stdin).get(sys.argv[1], ""))' "$2"
}

await_field() {
    local query=$1 field=$2 value=$3 result i
    for i in {1..25}; do
        result=$(active_field "$query" "$field")
        if [[ $result == "$value" ]]; then return 0; fi
        sleep .1
    done
    echo "Se esperaba $query.$field=$value, se obtuvo $result." >&2
    return 1
}

check_keys() {
    local original next first second
    wtype -M logo -k 2 -m logo
    await_field activeworkspace id 2
    wtype -M logo -k 1 -m logo
    await_field activeworkspace id 1
    foot --app-id=test-one /usr/bin/sleep 60 >one.log 2>&1 &
    first=$!
    children+=("$first")
    await_field activewindow class test-one
    foot --app-id=test-two /usr/bin/sleep 60 >two.log 2>&1 &
    second=$!
    children+=("$second")
    await_field activewindow class test-two
    wtype -M alt -k Tab -m alt
    await_field activewindow class test-one
    wtype -M alt -M shift -k Tab -m shift -m alt
    await_field activewindow class test-two
    original=$(active_field activeworkspace tiledLayout)
    if [[ -z $original ]]; then hyprctl -j activeworkspace; return 1; fi
    wtype -M logo -k Tab -m logo
    sleep .3
    next=$(active_field activeworkspace tiledLayout)
    [[ -n $next && $next != "$original" ]] || { hyprctl -j activeworkspace; return 1; }
    wtype -M logo -M shift -k Tab -m shift -m logo
    await_field activeworkspace tiledLayout "$original"
    wtype -M logo -M shift -k n -m shift -m logo
    sleep .5
    [[ $(count_drawers) == 1 ]] || { echo 'No abrió la bandeja desde teclado.'; return 1; }
    wtype -k Escape
    sleep .5
    [[ $(count_drawers) == 0 ]] || { echo 'Escape no cerró la bandeja.'; return 1; }
    kill "$first" "$second"
    wait "$first" || true
    wait "$second" || true
    unset 'children[-1]' 'children[-1]'
    echo "Teclado virtual · escritorios, Alt + Tab, Super + Tab ($original → $next → $original), notificaciones y Escape."
}
