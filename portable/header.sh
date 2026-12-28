#!/usr/bin/env bash
set -euo pipefail
umask 077
for cmd in mktemp tail sha256sum tar gzip; do
    command -v "$cmd" >/dev/null || { echo "Falta $cmd. Instalá coreutils, tar y gzip." >&2; exit 1; }
done
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
trap 'exit 130' INT TERM HUP
tail -c '@SIZE@' -- "$0" > "$dir/ambar.tgz"
if ! (cd "$dir" && printf '%s  ambar.tgz\n' '@HASH@' | sha256sum --quiet -c -); then
    echo 'Archivo incompleto o modificado. No se instaló nada.' >&2
    exit 1
fi
tar -xzf "$dir/ambar.tgz" --no-same-owner -C "$dir"
bash "$dir/Instalar.sh" "$@"
exit 0
