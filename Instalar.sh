#!/usr/bin/env bash
set -euo pipefail
umask 077
repo=$(cd -- "$(dirname -- "$0")" && pwd)
mode=${1:---help}
usage() {
    cat <<'USAGE'
Ambar · Linux con Hyprland y Quickshell
  --check           Comprueba requisitos y muestra el plan de instalación.
  --install         Instala Ambar con las dependencias disponibles.
  --packages        Instala las dependencias de Arch con Pacman y prepara Ambar.
  --deps-only       Instala solo las dependencias de Arch.
  --update          Reemplaza una instalación de Ambar con respaldo previo.
  --restore RUTA    Restaura la configuración de un respaldo.
  --uninstall       Restaura el estado anterior a la primera instalación limpia.
  --verify          Comprueba la integridad del contenido de la entrega.
  --preview-sddm    Abre la vista de prueba del tema con SDDM para Qt 6.
  --sddm            Instala y selecciona el tema Ambar en SDDM.
  --restore-sddm    Recupera la selección anterior del tema de SDDM.

Ejecutá el instalador desde tu usuario normal. Guardá el trabajo y las grabaciones
antes de instalar desde otra sesión. Los paquetes siguen instalados al restaurar.
USAGE
}
case "$mode" in
    --help|-h) usage; exit 0 ;;
    --restore) [[ $# == 2 ]] || { usage; exit 2; } ;;
    --install|--packages|--deps-only|--check|--update|--uninstall|--verify|--preview-sddm|--sddm|--restore-sddm)
        [[ $# == 1 ]] || { usage; exit 2; } ;;
    *) usage; exit 2 ;;
esac

if [[ -f "$repo/SHA256SUMS" ]]; then
    (cd "$repo" && sha256sum --quiet -c SHA256SUMS)
elif [[ $mode == --verify ]]; then
    echo 'Esta copia no tiene el manifiesto de la entrega. Generala con bash scripts/portable.sh.' >&2
    exit 1
fi
if [[ $mode == --verify ]]; then
    echo 'Contenido verificado.'
    exit 0
fi
if [[ $(uname -s) != Linux ]] || (( EUID == 0 )); then
    echo 'Usá Linux y tu cuenta normal, sin ejecutar el instalador como root.' >&2
    exit 1
fi

run_as_root() {
    if command -v sudo >/dev/null; then
        sudo "$@"
    elif command -v doas >/dev/null; then
        doas "$@"
    else
        local command
        printf -v command ' %q' "$@"
        su -c "exec $command" root
    fi
}

arch_packages() {
    if [[ ! -e /etc/arch-release ]] || ! command -v pacman >/dev/null; then
        echo 'La instalación automática de paquetes usa Arch Linux. En otra distribución instalá los equivalentes.' >&2
        exit 1
    fi
    run_as_root pacman -Syu --needed "$@"
}

if [[ $mode == --packages || $mode == --deps-only ]]; then
    mapfile -t packages < "$repo/portable/packages.txt"
    arch_packages "${packages[@]}"
    [[ $mode != --deps-only ]] || exit 0
    mode=--install
fi
if [[ $mode == --sddm ]]; then
    if [[ -e /etc/arch-release ]] && ! pacman -Q sddm qt6-imageformats inter-font >/dev/null 2>&1; then
        arch_packages sddm qt6-imageformats inter-font
    fi
    if ! command -v sddm-greeter-qt6 >/dev/null; then
        echo 'Instalá SDDM con su greeter para Qt 6 y el complemento de imágenes WebP.' >&2
        exit 1
    fi
fi
if ! command -v python3 >/dev/null; then
    echo 'Falta Python 3.10 o posterior. En Arch podés usar --packages.' >&2
    exit 1
fi
case "$mode" in
    --preview-sddm) exec python3 -I "$repo/portable/sddm.py" "$mode" ;;
    --sddm|--restore-sddm)
        run_as_root python3 -I "$repo/portable/sddm.py" "$mode"
        ;;
    --restore) exec python3 -B "$repo/fuentes/ambar/restore.py" "$mode" "$2" ;;
    *) exec python3 -B "$repo/fuentes/ambar/restore.py" "$mode" ;;
esac
