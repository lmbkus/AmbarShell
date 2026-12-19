[ambar](../../README.md) / [Manual](README.md) · [English](../install.md)

# Instalar ambar en Arch Linux

[Preparación](#preparar-el-proyecto) · [Ensayo](#ensayo-opcional) · [Instalación](#elegir-una-modalidad) · [Primer inicio](#primer-inicio) · [Recuperación](#restaurar)

Usá tu cuenta habitual en un Arch Linux ya instalado. La configuración de referencia usa Hyprland 0.57.2 con Lua, Quickshell 0.3.2 y escala 1. La barra aparece en una pantalla principal y las demás reciben el fondo.

> [!IMPORTANT]
> Guardá tu trabajo y hacé una copia de los archivos que personalizaste. Comprobá que podés iniciar sesión en una consola de texto con **Ctrl + Alt + F3**. Cambiar de consola deja la sesión gráfica abierta. Antes de aplicar los cambios, salí de Hyprland.

## Preparar el proyecto

En GitHub, elegí **Code → Download ZIP**. Extraé el archivo fuera de `~/.config` y abrí una terminal en la carpeta que contiene `install.sh`. Si tenés el paquete `ambar-github.tar.gz` en `~/Downloads`, también podés extraerlo en una carpeta nueva con este bloque.

```bash
mkdir -p "$HOME/Projects" &&
  work=$(mktemp -d "$HOME/Projects/ambar-XXXXXX") &&
  tar -xzf "$HOME/Downloads/ambar-github.tar.gz" -C "$work" &&
  cd "$work/ambar" &&
  pwd
```

Si preferís Git, copiá la URL de **Code → HTTPS** y pegala cuando te la pida este bloque. Necesitás Git y un destino libre en `~/Projects/ambar`.

```bash
read -r -p 'HTTPS URL > ' repo &&
  mkdir -p "$HOME/Projects" &&
  git clone -- "$repo" "$HOME/Projects/ambar" &&
  cd "$HOME/Projects/ambar" &&
  pwd
```

Usá un solo método. Anotá la ruta que muestra `pwd` para volver con `cd` después de cerrar la sesión. Verificá que aparezcan la versión 1.0.0 y los cinco archivos.

```bash
cat VERSION
ls install.sh install.py packages.txt hyprland.lua ambar/ui/shell.qml
```

## Ensayo opcional

Con las dependencias instaladas, `python3 tests/simulate.py` ensaya la instalación y recuperación con un directorio personal temporal y rutas XDG aisladas. Ejecuta el validador local de Hyprland. Deberías ver cuatro líneas `PASS`. La última confirma que los tres archivos de ejemplo se restauraron byte por byte.

## Elegir una modalidad

### Con paquetes

Revisá [las dependencias](dependencies.md) y leé la lista con `cat packages.txt`. Necesitás Arch al día, conexión a internet y permisos para usar Pacman. Ejecutá este comando desde la raíz del proyecto.

```bash
bash install.sh --packages
```

La instalación ejecuta `sudo pacman -S --needed` con los 54 paquetes. Revisá la transacción. Las bases de datos, la actualización general y la activación de servicios de red quedan a tu cargo. Si Pacman falla, la instalación de archivos se detiene. Si cancelás después, los paquetes que ya aceptaste permanecen instalados.

### Solo archivos

Si ya tenés las dependencias, consultá el plan sin cambiar la configuración.

```bash
bash install.sh --check
```

Buscá `Preflight OK`, el listado de rutas y el mensaje `Plan only. No files changed.` al final. Si hay un error, resolvé primero el que aparece al inicio. Los avisos de herramientas opcionales indican funciones que pueden faltar. Cuando termines de revisar el plan, salí de Hyprland e instalá los archivos con este comando.

```bash
bash install.sh --files-only
```

### Leer el plan

| Mensaje | Qué significa |
| --- | --- |
| `Create` | La ruta todavía no existe. |
| `Replace` | Se guarda el estado anterior y se reemplaza la ruta gestionada. |
| `Preserve` | Se aparta el destino actual con un nombre propio en la misma carpeta. |
| `Move` | La configuración que Hyprland tenía seleccionada se mueve a la nueva ubicación. |
| `Install Ambar defaults? [y/N]` | Escribí **y** para seguir o pulsá **Enter** para cancelar. |
| `Ambar installed. Backup:` | Guardá la ruta de la copia que aparece al final. |

En una primera instalación sin configuración previa, el instalador puede continuar sin preguntar. Si la validación final de Hyprland falla, revierte los archivos afectados.

Si hay dos instalaciones, comprobá el origen junto a `Use the setup referenced by Hyprland`. De ahí salen el fondo, las preferencias, las miniaturas, el estado y las copias. Un fondo incluido que ya no exista se reemplaza por Bridge. Si el origen es incorrecto, cancelá. Conservá las carpetas `ambar-preserved-…` y el registro `preserved.json` para poder restaurar. Los dos historiales de portapapeles quedan separados.

## Primer inicio

Elegí Hyprland en tu gestor de acceso o ejecutá `start-hyprland` en la consola de texto. Se inicia Quickshell, se solicita el agente de autorización y se arrancan Mako e Hypridle si hace falta. Evitá duplicar la barra y los servicios de fondos o notificaciones.

1. Con **Super + Enter** abrí Kitty. Usá **Super + Ctrl + Enter** para abrir Foot si falla. **Super + F1** busca atajos.
2. Comprobá el teclado antes de bloquear. El valor inicial es `us`. Usá **Super + Shift + E**, editá `kb_layout` en `input` y pulsá **Super + Ctrl + R** para recargar. Probá en Kitty las teclas que vas a necesitar.
3. En un espacio vacío con Master, abrí cuatro terminales. Una queda a la izquierda y tres a la derecha. Consultá [ventanas](tiling.md) si se superponen.
4. Probá **Super + Shift + A** y **Esc**. Abrí **Super + coma**, pulsá **8** y elegí una paleta. **Ctrl + S** guarda.
5. Ejecutá las comprobaciones siguientes en Kitty. Revisá los errores de configuración, los comandos de Bash y el aviso en **Super + Shift + N**.

```bash
hyprctl configerrors
type ambar-menu
type dolphin
fastfetch
notify-send 'Ambar' 'Desktop ready'
```

**Super + Alt + A** reinicia la barra y reemplaza su registro. **Super + Ctrl + R** recarga Hyprland. Para probar el menú de sesión, pulsá **Super + Escape** y salí con **Esc**. Configurá el [tema de acceso de SDDM](sddm.md) solo si lo querés usar.

## Archivos y copias

| Ruta habitual | Contenido |
| --- | --- |
| `~/.config/hypr/hyprland.lua` | Arranque, distribución y atajos |
| `~/.config/ambar/` | Interfaz, utilidades, fondos, enlace `active` y recuperación |
| `~/.bashrc` | Prompt, menú y atajos |
| `~/.config/kitty/kitty.conf` | Inclusión de la configuración de terminal |
| `~/.vimrc` y `~/.config/nvim/init.lua` | Integraciones cuando corresponden. Se conserva una configuración personal de Neovim |
| `~/.local/share/applications/` | Ambar Files, Ambar Settings e integración de Dolphin. Las entradas personales tienen prioridad |
| `~/.local/state/ambar/` | Copias fechadas, preferencias, historial y registro |
| `~/.cache/ambar/cards/` | Miniaturas y colores |

Se respetan las [rutas XDG](privacy.md) y `KITTY_CONFIG_DIRECTORY`. Para Bash y Kitty con enlaces simbólicos el instalador imprime la línea que podés integrar manualmente. Rechaza enlaces simbólicos en la configuración Lua de Hyprland y en la carpeta de ambar. Verificá la propiedad y el origen de cada ruta antes de resolver una colisión.

## Restaurar

Si activaste el historial y querés borrarlo, pulsá **Super + Ctrl + V** y confirmá antes de salir. Guardá tu trabajo, cerrá Hyprland y entrá en una consola con el mismo usuario. Revisá la copia indicada.

```bash
base="${XDG_CONFIG_HOME:-$HOME/.config}/ambar"
cat "$base/backup"
```

Si corresponde a la instalación que querés recuperar, ejecutá el script de restauración.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/restore.py"
```

Buscá el mensaje `Restored.` y la ruta de los archivos desplazados. Se conservan paquetes, preferencias y grabaciones. Si antes no usabas Hyprland, volvé a la sesión anterior. [SDDM se revierte por separado](sddm.md#volver-al-tema-anterior).

[Uso diario](desktop.md) · [Soluciones](troubleshooting.md) · [Manual](README.md)
