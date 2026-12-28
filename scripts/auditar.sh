#!/usr/bin/env bash
set -euo pipefail
umask 077
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
if (( $# > 1 )) || [[ $# == 1 && ! -f $1 ]]; then
    echo 'Uso: bash scripts/auditar.sh [ruta/a/Instalar.sh-de-la-versión-anterior]' >&2
    exit 2
fi
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
bash "$repo/scripts/verificar.sh"
bash "$repo/tests/sddm.sh"
bash "$repo/tests/portable.sh"
bash "$repo/scripts/portable.sh" "$scratch/Ambar.run" "$scratch/Ambar.zip"
unzip -q "$scratch/Ambar.zip" -d "$scratch"
release="$scratch/Ambar"
bash "$release/Instalar.sh" --verify
AMBAR_TEST_KEYS=1 AMBAR_TEST_MODE=1280x720 bash "$release/tests/wayland.sh" --installer "$release/Instalar.sh"
AMBAR_TEST_MODE=1920x1080 bash "$release/tests/wayland.sh"
AMBAR_TEST_KEYS=1 AMBAR_TEST_MODE=1600x900 AMBAR_TEST_RECORDING=1 AMBAR_TEST_AUDIO=1 \
    bash "$release/tests/wayland.sh" --installer "$@" "$release/Instalar.sh"
echo "Pruebas de Ambar completadas en perfiles temporales."
