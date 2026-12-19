<h1 align="center">ambar</h1>
<p align="center">Un escritorio para Arch Linux con Hyprland y Quickshell, de <a href="https://github.com/lmbkus">@lmbkus</a>.</p>
<p align="center"><strong>Español</strong> · <a href="README.en.md">English</a></p>

[![Vista del notch abierto sobre el fondo de la ciudad](ambar/media/overview.jpg)](ambar/media/ambar.mp4)

<p align="center"><a href="ambar/media/ambar.mp4">Video · 24 s</a> · <a href="ambar/docs/es/install.md">Instalación</a> · <a href="ambar/docs/es/shortcuts.md">Atajos</a> · <a href="ambar/docs/es/README.md">Guías</a> · <a href="ambar/docs/es/troubleshooting.md">Soluciones</a></p>

La primera ventana se abre a la izquierda y las siguientes se apilan a la derecha. Con un clic en el reloj podés controlar la música, grabar una nota de voz o cambiar el fondo sin mover tus ventanas. Cada espacio de trabajo puede tener su propia distribución.

| [Colores individuales](ambar/docs/es/customize.md) | [Notas de voz](ambar/docs/es/desktop.md#notas-de-voz) |
| :---: | :---: |
| ![Siete controles de color en Details](ambar/media/details.jpg) | ![Grabación de voz desde el notch](ambar/media/voice.jpg) |
| [**Menú de sesión**](ambar/docs/es/desktop.md#sesión) | [**Acceso con SDDM**](ambar/docs/es/sddm.md) |
| ![Acciones de bloqueo, salida, reinicio y apagado](ambar/media/session.jpg) | ![Campo de contraseña sobre las flores rojas](ambar/media/login.jpg) |

Las imágenes y el video muestran los componentes QML con datos de ejemplo. [Qué se probó en la primera edición](ambar/docs/es/releases/1.0.0-checks.md).

## Instalación

La versión 1.0.0 toma como referencia Hyprland 0.57.2 con configuración Lua y Quickshell 0.3.2. La barra y los paneles usan la pantalla principal. El teclado inicial es US.

> [!IMPORTANT]
> Hacé una copia de tus archivos personales y comprobá que podés iniciar sesión desde una consola de texto. El instalador gestiona `~/.config/hypr/hyprland.lua` y `~/.config/ambar/` e integra otras aplicaciones. Revisá [qué archivos cambia](ambar/docs/es/install.md#archivos-y-copias) antes de continuar.

Descargá el proyecto desde **Code → Download ZIP** o clonalo con Git. Desde la raíz del repositorio, entrá al proyecto con `cd ambar`. Ahí está `install.sh`. Usá tu cuenta habitual, sin `sudo`. Para aplicar los cambios, guardá tu trabajo y salí de Hyprland.

| Si ya tenés las dependencias | Si te faltan paquetes en Arch al día |
| --- | --- |
| Ejecutá `bash install.sh --check`. Si el plan es correcto, seguí con `bash install.sh --files-only`. | Revisá [los paquetes](ambar/docs/es/dependencies.md) y ejecutá `bash install.sh --packages`. Pacman te pide permisos para instalarlos. |

Guardá la ruta de **Backup**. Elegí Hyprland en tu pantalla de acceso o ejecutá `start-hyprland` desde una consola de texto. El [tema de SDDM](ambar/docs/es/sddm.md) se instala por separado.

## Para empezar

**Super** es la tecla de Windows. Buscá cualquier combinación con **Super + F1**.

| Acción | Atajo |
| --- | --- |
| Abrir Kitty, el lanzador o Dolphin | Super + Enter · Super + D · Super + O |
| Abrir el notch o la bandeja de notificaciones | Super + Shift + A · Super + Shift + N |
| Cambiar entre Master, Dwindle y Monocle | Super + Tab |
| Elegir otro fondo o volver a Bridge | Super + P · Super + Ctrl + P |
| Iniciar o guardar una nota de voz | Super + Alt + V |
| Abrir la carpeta de notas de voz | Super + Alt + Shift + V |
| Grabar pantalla o región y detener la grabación | Super + Shift + R · Super + Alt + R |
| Bloquear o abrir el menú de sesión | Super + X · Super + Escape |

### Hacer que el borde activo tenga un solo color

Abrí **Settings** con **Super + coma** y pulsá **9**. En **Details**, escribí el mismo valor, por ejemplo `#bc94ff`, en **Focused border** y **Gradient end**. Guardá con **Ctrl + S**. Para recuperar el color de la paleta, elegí **A** en ambos campos y volvé a guardar.

Con **8** podés elegir entre [64 paletas](ambar/docs/es/palettes.md) o seguir el fondo. [Dolphin y Fastfetch](ambar/docs/es/apps.md) también usan la paleta. Los ajustes individuales del borde se mantienen al cambiar de fondo.

### Guardar una nota y limpiar las notificaciones

En **Overview → Voice**, hablá y pulsá **Save**. Vas a encontrar el archivo en `~/Music/Voice Notes/`. Elegí FLAC u Opus en **Settings → Recording**. Para vaciar los avisos activos y recientes, abrí **Inbox → Clear all → Confirm**. **Dismiss** conserva el historial.

## Volver a tu configuración anterior

Fuera de Hyprland, verificá la copia con `cat "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/backup"`. Si es la correcta, ejecutá este comando con tu usuario habitual.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/restore.py"
```

Se conservan los paquetes, las preferencias y las grabaciones. [Recuperación paso a paso](ambar/docs/es/install.md#restaurar) · [Revertir SDDM](ambar/docs/es/sddm.md#volver-al-tema-anterior)

## Más información

[Manual completo](ambar/docs/es/README.md) · [Privacidad](ambar/docs/es/privacy.md) · [Comandos](ambar/docs/es/commands.md) · [Contribuir](ambar/CONTRIBUTING.es.md) · [Cambios](ambar/CHANGELOG.es.md)
