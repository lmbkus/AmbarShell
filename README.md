# AmbarShell

Escritorio para Hyprland y Quickshell en Arch Linux. [English](README.en.md)

![Escritorio de AmbarShell](docs/diseno/escritorio.jpg)

## Instalación en Arch Linux

Esta guía parte de una instalación de Arch Linux con conexión a Internet, controladores gráficos compatibles con Wayland y una cuenta de usuario con acceso a `sudo`. El instalador incluye Hyprland, Quickshell y las aplicaciones de la sesión.

### 1. Abrir una consola

Guardá tu trabajo y cerrá la sesión gráfica si hay una abierta. Presioná **Ctrl + Alt + F3** para abrir una consola de texto (TTY). Ingresá tu usuario y contraseña. Si ya estás en una consola, seguí con el paso 2.

Ejecutá `Instalar.sh` con tu cuenta habitual. El instalador solicita permisos de administrador cuando necesita instalar paquetes.

### 2. Descargar AmbarShell

Actualizá Arch e instalá Git. Confirmá la operación cuando Pacman muestre la lista de paquetes.

```bash
sudo pacman -Syu --needed git
```

Descargá el repositorio y entrá en la carpeta del proyecto.

```bash
cd "$HOME"
git clone --depth 1 https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
```

### 3. Instalar las dependencias

```bash
bash Instalar.sh --deps-only
```

Ingresá tu contraseña si se solicita y revisá la [lista de paquetes](portable/packages.txt) que instalará Pacman. Cuando termine, comprobá que los componentes de Hyprland, Quickshell y Qt estén disponibles.

```bash
bash Instalar.sh --check
```

La comprobación muestra qué archivos se van a crear o reemplazar. Si aparece un error, resolvelo antes de continuar y repetí la comprobación.

### 4. Instalar la configuración

```bash
bash Instalar.sh --install
```

Si aparece la pregunta `Confirmá el reemplazo de Ambar y Hyprland con respaldo. [s/N]`, escribí `s` y presioná **Enter** para aceptar. Presionar **Enter** sin escribir nada cancela la operación.

El instalador guarda una copia de los archivos afectados, configura la sesión e integra Bash, Kitty y Vim. Conserva la configuración existente de Neovim.

Al finalizar, buscá `Hyprland config OK` y `Ambar instalado. Iniciá una sesión de Hyprland.` Guardá la ruta que aparece junto a `Respaldo`.

| Ruta predeterminada | Contenido |
| --- | --- |
| `~/.config/ambar/` | Interfaz, servicios y ajustes de AmbarShell |
| `~/.config/hypr/hyprland.lua` | Configuración y atajos de Hyprland |
| `~/.config/hypr/ambar.local.lua` | Ajustes propios que Hyprland carga al final, si el archivo existe |
| `~/.local/state/ambar/` | Respaldos, preferencias y registros |

### 5. Elegir la distribución del teclado (opcional)

La sesión usa el teclado estadounidense (`us`). Para cambiarlo, abrí el archivo de ajustes locales.

```bash
nvim ~/.config/hypr/ambar.local.lua
```

Presioná **i** y agregá esta línea para un teclado latinoamericano. Para un teclado de España, usá `es` en lugar de `latam`.

```lua
hl.config({ input = { kb_layout = "latam" } })
```

Presioná **Esc**, escribí `:wq` y presioná **Enter** para guardar y salir.

### 6. Iniciar Hyprland

Desde la consola de texto, ejecutá el siguiente comando con tu usuario.

```bash
start-hyprland
```

Si usás un gestor de inicio de sesión, también podés seleccionar **Hyprland** en el menú de sesiones e ingresar con tu cuenta. AmbarShell arranca automáticamente con Hyprland.

### 7. Comprobar el escritorio

Presioná **Super + Enter** para abrir Kitty. **Super** es la tecla con el logotipo de Windows. Ejecutá ambos comandos dentro de Hyprland.

```bash
hyprctl configerrors
quickshell -p "$HOME/.config/ambar/ui/shell.qml" ipc call ambar health
```

El primer comando debe terminar sin errores de configuración. El segundo devuelve `ambar-panels` cuando la interfaz está lista. Si devuelve `loading`, esperá unos segundos y repetilo.

Probá **Super + R** para abrir el lanzador, **Super + ,** para entrar en Ajustes y **Super + F1** para consultar los [atajos](fuentes/ambar/shortcuts.txt).

## Inicio de sesión gráfico con SDDM (opcional)

Podés seguir iniciando Hyprland desde la consola. Para instalar SDDM y aplicar el tema de AmbarShell a todo el equipo, ejecutá lo siguiente.

```bash
cd "$HOME/AmbarShell"
bash Instalar.sh --sddm
```

El instalador configura el tema. Si el equipo aún no tiene un gestor de inicio de sesión habilitado y querés que SDDM arranque al encenderlo, habilitá el servicio.

```bash
sudo systemctl enable sddm.service
```

En el próximo arranque, seleccioná **Hyprland** en SDDM e iniciá sesión.

## Si la barra o los paneles no aparecen

Dentro de Hyprland, presioná **Super + Alt + A** para reiniciar AmbarShell. Si el problema continúa, abrí Kitty con **Super + Enter** y ejecutá el diagnóstico.

```bash
python3 "$HOME/.config/ambar/diagnostico.py"
```

Si Hyprland no llega a abrirse, volvé a la consola con **Ctrl + Alt + F3** y revisá la configuración instalada.

```bash
Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua"
```

## Desinstalar y recuperar la configuración anterior

Cerrá la sesión de Hyprland. Desde una consola de texto, ejecutá los siguientes comandos con la misma cuenta que usaste para instalar.

```bash
cd "$HOME/AmbarShell"
bash Instalar.sh --uninstall
```

Esto restaura los archivos de usuario guardados antes de la instalación. Los paquetes instalados con Pacman y la habilitación del servicio de SDDM se mantienen.

Si aplicaste el tema de SDDM, podés recuperar la selección anterior desde la misma carpeta.

```bash
bash Instalar.sh --restore-sddm
```
