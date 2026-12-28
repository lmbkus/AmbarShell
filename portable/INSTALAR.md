# Instalación y archivos de AmbarShell

La [instalación en Arch Linux](../README.md#instalación-en-arch-linux) incluye Hyprland con configuración Lua, Quickshell, Python con Pillow, PipeWire y las aplicaciones de la sesión. El instalador se ejecuta desde la raíz del proyecto con una cuenta de usuario normal.

## Modos de instalación

| Comando | Función |
| --- | --- |
| `bash Instalar.sh --packages` | Actualiza el sistema con Pacman, instala las dependencias y configura la sesión. |
| `bash Instalar.sh --deps-only` | Instala solo las dependencias de Arch Linux. |
| `bash Instalar.sh --check` | Comprueba los requisitos y muestra los archivos afectados. |
| `bash Instalar.sh --install` | Instala la configuración con las dependencias ya disponibles. |

En otras distribuciones, la instalación manual requiere los equivalentes de [packages.txt](packages.txt), Python 3.10 o posterior y una versión de Quickshell compatible con la versión instalada de Qt 6.

## Rutas

| Ruta predeterminada | Contenido |
| --- | --- |
| `~/.config/ambar/` | Componentes QML, servicios, temas y recursos |
| `~/.config/hypr/hyprland.lua` | Configuración de Hyprland y atajos |
| `~/.config/hypr/ambar.local.lua` | Opciones particulares del monitor, teclado y atajos. Se carga al final si existe |
| `~/.local/state/ambar/` | Preferencias, registros y respaldos |
| `~/.local/share/applications/` | Accesos a Ajustes y Dolphin |

El instalador respeta los directorios XDG. Integra Bash, Kitty y Vim mediante líneas de carga y conserva la configuración existente de Neovim. Una instalación nueva usa el teclado estadounidense. Para usar el teclado español, la opción en `ambar.local.lua` es `hl.config({input={kb_layout="es"}})`.

## SDDM

El tema de inicio de sesión es opcional y se aplica a todo el equipo. La vista previa requiere el greeter de SDDM para Qt 6.

![Vista previa del tema de SDDM con una cuenta de prueba](../docs/diseno/SDDM.png)

| Comando | Función |
| --- | --- |
| `bash Instalar.sh --preview-sddm` | Abrir la vista previa |
| `bash Instalar.sh --sddm` | Instalar y seleccionar el tema de Ambar |
| `bash Instalar.sh --restore-sddm` | Restaurar la selección de tema anterior |

La selección del tema no habilita el servicio de SDDM.

## Mantenimiento

El instalador muestra la ruta del respaldo al terminar. Las operaciones de restauración se ejecutan fuera de Hyprland. Los paquetes de Pacman permanecen instalados.

- `bash Instalar.sh --restore /ruta/al/respaldo` recupera una copia concreta.
- `bash Instalar.sh --uninstall` recupera el estado guardado antes de la instalación.
- `bash Instalar.sh --update` reemplaza los archivos de Ambar y conserva el fondo, las preferencias y el archivo local de Hyprland.
