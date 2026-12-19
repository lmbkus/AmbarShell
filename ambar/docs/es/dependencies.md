[ambar](../../README.md) / [Manual](README.md) · [English](../dependencies.md)

# Paquetes de Arch Linux

La opción `bash install.sh --packages` usa [packages.txt](../../packages.txt) con `pacman -S --needed` sobre las bases locales. Partí de un sistema Arch al día, con controladores gráficos, systemd, D-Bus y permisos para usar sudo con Pacman.

El chequeo requiere Bash y Python 3. Busca `Hyprland`, `hyprctl`, `quickshell`, `kitty`, `rofi`, `bash`, `hyprlock`, `hypridle` y `mako` en PATH, además del módulo `PIL`. Valida una configuración Lua temporal, los archivos fuente, la sintaxis y las rutas. Si faltan `wf-recorder`, `slurp`, `pactl`, `ffprobe`, `ffmpeg` o `fastfetch`, muestra advertencias. Es posible completar la instalación y que falten algunas funciones.

## Pantalla y sesión

| Paquete | Para qué se usa |
| --- | --- |
| `hyprland` | Compositor, distribución en Lua, atajos y `hyprctl` |
| `quickshell` | Barra, notch, ajustes, fondos, bandeja e IPC |
| `qt6-imageformats` | Decodificadores de imágenes adicionales de Qt |
| `hyprlock` | Bloqueo de la sesión con el tema generado |
| `hypridle` | Bloqueo por inactividad y apagado de pantalla |
| `hyprpicker` | Selector de color |
| `hyprpolkitagent` | Solicitudes gráficas de autorización dentro de la sesión |
| `xdg-desktop-portal-hyprland` | Portal de Hyprland para acciones como compartir pantalla |
| `xdg-desktop-portal-gtk` | Portal general para acciones como elegir archivos |
| `xdg-utils` | Apertura de enlaces y archivos |
| `xorg-xwayland` | Compatibilidad con aplicaciones X11 |
| `mesa` | Bibliotecas gráficas para hardware compatible |
| `mesa-utils` | Diagnóstico gráfico opcional |

## Aplicaciones e integración

| Paquete | Para qué se usa |
| --- | --- |
| `kitty` | Terminal principal, proyectos, editor y herramientas flotantes |
| `foot` | Terminal de respaldo con Super + Ctrl + Enter |
| `rofi` | Lanzador, menú de acciones y selectores |
| `mako` | Avisos emergentes y `makoctl` para la bandeja |
| `libnotify` | `notify-send` para avisos y pruebas |
| `fastfetch` | Resumen del sistema en Bash con la paleta activa |
| `dolphin` | Gestor de archivos para los atajos de carpetas |
| `breeze` | Estilo de controles de KDE |
| `breeze-icons` | Iconos de KDE |
| `plasma-integration` | Integración de KDE con Qt |
| `kio-extras` | Protocolos adicionales y vistas previas en Dolphin |
| `gvfs` | Acceso a archivos para aplicaciones con GIO |
| `neovim` | Editor, notas y proyectos |
| `git` | Información de repositorios en el prompt y trabajo con proyectos |
| `firefox` | Navegador con Super + B |
| `btop` | Monitor de procesos y del sistema |

## Ejecución y conectividad

| Paquete | Para qué se usa |
| --- | --- |
| `bash` | Inicio del instalador, prompt y menú interactivo |
| `python` | Instalador, datos del sistema y acciones del escritorio |
| `python-pillow` | Lectura de imágenes, miniaturas y muestreo de color |
| `python-dbus` | Acceso por D-Bus a iwd autónomo |
| `python-gobject` | Bucle de eventos GLib para iwd |
| `procps-ng` | `pgrep` y `pkill` para procesos de la sesión |
| `dbus` | Entorno de sesión y comunicación entre servicios |
| `networkmanager` | `nmcli` cuando NetworkManager está activo |

## Audio, capturas y portapapeles

| Paquete | Para qué se usa |
| --- | --- |
| `pipewire` | Servicios de audio y multimedia |
| `pipewire-pulse` | Compatibilidad con PulseAudio para micrófono y monitor de salida |
| `wireplumber` | Enrutamiento del audio y `wpctl` |
| `pavucontrol` | Mezclador gráfico con Super + Shift + X |
| `brightnessctl` | Brillo de pantalla en portátiles |
| `playerctl` | Teclas multimedia con reproductores MPRIS |
| `wl-clipboard` | `wl-copy` y `wl-paste` para capturas e historial |
| `cliphist` | Historial opcional del portapapeles |
| `grim` | Capturas del escritorio, ventanas y regiones |
| `slurp` | Selección de un área en imágenes y videos |
| `wf-recorder` | Grabación de pantalla o región con libx264 |
| `ffmpeg` | Grabación de voz en FLAC u Opus y verificación con `ffprobe` |
| `libpulse` | `pactl` para buscar entradas, salidas y monitores |

## Fuentes e iconos

| Paquete | Para qué se usa |
| --- | --- |
| `inter-font` | Texto de los paneles, avisos y bloqueo |
| `ttf-jetbrains-mono-nerd` | Texto de la terminal y glifos de iconos |
| `noto-fonts-emoji` | Fuente alternativa para emojis |
| `papirus-icon-theme` | Papirus Dark en Dolphin y el lanzador |

Si ya tenés iwd autónomo, conservá ese servicio. La instalación no activa un gestor de red. Usá uno solo por interfaz. [Wi-Fi](apps.md#wi-fi) · [Pruebas de desarrollo](../../CONTRIBUTING.es.md) · [Volver a la instalación](install.md)
