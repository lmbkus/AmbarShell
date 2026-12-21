# Instalar Ambar

[Inicio](../../README.md) · [English](../README.md) · [Tema de SDDM](sddm.md)

1. Hacé una copia de tus dotfiles. Revisá las reglas de monitor, teclado y atajos de [hyprland.lua](../../hyprland.lua). Necesitás Hyprland compatible con Lua y Quickshell compilado para tu versión de Qt.
2. Cloná el repositorio como indica el README. Desde la carpeta del proyecto, ejecutá `bash install.sh --deps-only`. Revisá la lista de pacman. Si ya tenés las dependencias, podés saltarte este paso.
3. Ejecutá `bash install.sh --check`. Revisá los destinos y resolvé cualquier error antes de continuar.
4. Para instalar el escritorio completo usá `bash install.sh --files-only`. Anotá la ruta del respaldo. Si querés conservar el Lua de una instalación de Ambar compatible, usá en su lugar `bash install.sh --shell-only --check` y después `bash install.sh --shell-only`. En ese caso los atajos y layouts anteriores siguen activos.
5. Cerrá la sesión y elegí Hyprland. Desde una TTY podés usar `start-hyprland`. Probá **Super + Enter**, **Super + D** y los dos laterales. Usá **Super + ,** para elegir una paleta, guardá y comprobá el color del bloc. El texto se pierde al reiniciar Ambar.
6. Si falla la barra, consultá `hyprctl configerrors` y `qs list`. Usá `qs log -i ID` con el identificador que figure allí. Si la sesión no abre, entrá por **Ctrl + Alt + F3**.

## Restauración

Fuera de la sesión gráfica y con el mismo usuario, ejecutá lo siguiente y volvé a iniciar sesión.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/restore.py"
```

La restauración recupera archivos del usuario. Los paquetes y el tema opcional de SDDM se administran aparte.
