#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if (( EUID == 0 )); then
    printf '%s\n' 'Run as your regular user. Pacman will ask for sudo.'
    exit 1
fi
if (( $# > 1 )) && [[ "$*" != "--shell-only --check" && "$*" != "--check --shell-only" ]]; then
    printf '%s\n' 'Invalid combination. Use --shell-only --check to preview an update.'
    exit 2
fi
case "${1:-}" in
    --packages|--deps-only)
        mapfile -t packages < packages.txt
        sudo pacman -S --needed "${packages[@]}"
        if [[ $1 == --deps-only ]]; then exit 0; fi
        ;;
    --files-only|"") ;;
    --check|--shell-only) exec python3 install.py "$@" ;;
    *) printf '%s\n' 'Usage: bash install.sh [--deps-only | --packages | --files-only | --check | --shell-only [--check]]'; exit 2 ;;
esac
exec python3 install.py
