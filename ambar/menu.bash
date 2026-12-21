#!/usr/bin/env bash
set -u
base="${XDG_CONFIG_HOME:-$HOME/.config}/ambar"
[[ -t 0 && -t 1 ]] || { printf 'Open this menu in a terminal.\n' >&2; exit 1; }
[[ -r "$base/control.py" ]] || { printf 'Install Ambar first.\n' >&2; exit 1; }
titles=('Calendar' 'Notifications' 'Wallpapers' 'Dolphin' 'Projects' 'Music' 'Quiet mode' 'Shortcuts' 'Lock screen')
actions=(calendar inbox gallery files project player quiet help lock paste network settings record voice voice-notes)
selected=0
finish_menu() {
    printf '\e[0m\e[?25h\e[?1049l'
}
trap finish_menu EXIT
trap 'exit 130' INT TERM HUP
printf '\e[?1049h\e[?25l'
while :; do
    printf '\e[H\e[2J\n   \e[1;33m◒   A M B A R\e[0m    \e[90m/   Quick actions\e[0m\n\n'
    for i in "${!titles[@]}"; do
        if (( i == selected )); then
            printf '   \e[30;43m  %d   %-21s ›  \e[0m\n' "$((i+1))" "${titles[i]}"
        else
            printf '     \e[90m%d\e[0m   %s\n' "$((i+1))" "${titles[i]}"
        fi
    done
    printf '\n   \e[90m↑ ↓  Move   Enter  Open   R  Screen   V  Voice   N  Clips   S  Settings   C  Clipboard   W  Wi-Fi   Q  Quit\e[0m'
    IFS= read -rsn1 key || exit
    if [[ $key == $'\e' ]]; then
        IFS= read -rsn2 -t 0.13 key || exit 0
    fi
    case $key in
        '[A'|k) selected=$(((selected+8)%9));;
        '[B'|j) selected=$(((selected+1)%9));;
        [1-9]) selected=$((key-1)); break;;
        '') break;;
        r|R) selected=12; break;;
        v|V) selected=13; break;;
        n|N) selected=14; break;;
        s|S) selected=11; break;;
        c|C) selected=9; break;;
        w|W) selected=10; break;;
        q|Q) exit 0;;
    esac
done
finish_menu
trap - EXIT INT HUP TERM
exec python3 "$base/control.py" "${actions[selected]}"
