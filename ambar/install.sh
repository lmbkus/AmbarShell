#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if (( EUID == 0 )); then
    printf '%s\n' 'Run as your regular user. Pacman will ask for sudo.'
    exit 1
fi
case "${1:-}" in
    --packages)
        mapfile -t packages < packages.txt
        sudo pacman -S --needed "${packages[@]}"
        ;;
    --files-only|"") ;;
    --check) exec python3 install.py --check ;;
    *) printf '%s\n' 'Usage: bash install.sh [--packages | --files-only | --check]'; exit 2 ;;
esac
exec python3 install.py
