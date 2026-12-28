#!/usr/bin/env bash
set -euo pipefail
umask 077
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
out=${1:-"$repo/Ambar.run"}
zip_out=${2:-}
if (( $# == 0 )); then zip_out="$repo/Ambar.zip"; fi
[[ $out = /* ]] || out="$PWD/$out"
[[ $out == *.run && ! -L $out && ! -d $out ]] || { echo 'Esperaba una salida .run sin enlaces.' >&2; exit 2; }
if [[ -n $zip_out ]]; then
    [[ $zip_out = /* ]] || zip_out="$PWD/$zip_out"
    [[ $zip_out == *.zip && ! -L $zip_out && ! -d $zip_out ]] || { echo 'Esperaba una salida .zip sin enlaces.' >&2; exit 2; }
fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
root="$tmp/files"
mkdir -p "$root"
cd "$repo"
copy() {
    local file=$1 mode=644
    [[ -f $file && ! -L $file && $file != *..* ]] || { echo "Falta un archivo normal: $file" >&2; exit 1; }
    if [[ -x $file ]]; then mode=755; fi
    install -Dm"$mode" -- "$file" "$root/$file"
}
while IFS= read -r file; do copy "fuentes/$file"; done < portable/files.txt
for file in .gitignore .gitattributes Instalar.sh VERSION themes/*.colors \
    README{,.en}.md CHANGELOG.md CONTRIBUTING.md CREDITS.md DISENO.md \
    docs/AUDITORIA.md docs/diseno/*.{jpg,png} portable/{INSTALAR.md,*.sh,*.txt,sddm.py} \
    scripts/*.sh tests/*.{sh,py} tests/design/{layout.lua,*_test.py,tst_*.qml} tests/sddm/*.{py,qml}; do
    copy "$file"
done
(
    cd "$root"
    find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > "$tmp/SHA256SUMS"
    mv "$tmp/SHA256SUMS" SHA256SUMS
    tar --sort=name --format=gnu --mtime=@0 --owner=0 --group=0 --numeric-owner -cf - . | gzip -n -9 > "$tmp/ambar.tgz"
)
hash=$(sha256sum "$tmp/ambar.tgz")
size=$(stat -c %s "$tmp/ambar.tgz")
sed -e "s/@HASH@/${hash%% *}/" -e "s/@SIZE@/$size/" portable/header.sh > "$tmp/Ambar.run"
cat "$tmp/ambar.tgz" >> "$tmp/Ambar.run"
bash "$tmp/Ambar.run" --verify
if [[ -n $zip_out ]]; then
    python3 - "$root" "$tmp/Ambar-instalacion.zip" <<'PY'
from pathlib import Path
import sys
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

root, output = map(Path, sys.argv[1:])
files = sorted(path for path in root.rglob("*") if path.is_file())
with ZipFile(output, "w", compression=ZIP_DEFLATED, compresslevel=9) as archive:
    for path in files:
        name = "Ambar/" + path.relative_to(root).as_posix()
        info = ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
        info.create_system = 3
        info.external_attr = path.stat().st_mode << 16
        archive.writestr(info, path.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
with ZipFile(output) as archive:
    if archive.testzip():
        raise SystemExit("No se pudo verificar el ZIP.")
PY
    install -m644 "$tmp/Ambar-instalacion.zip" "$zip_out"
    sha256sum "$zip_out"
fi
install -m755 "$tmp/Ambar.run" "$out"
sha256sum "$out"
