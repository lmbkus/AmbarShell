# ambar

Español · [English](README.en.md) · [Ver el video de 24 segundos](ambar/media/ambar.mp4)

Estos son mis dotfiles para Hyprland en Arch Linux. La barra, el notch y los ajustes están hechos con Quickshell.

Quería tener el editor de un lado y poder abrir un par de terminales del otro sin acomodar las ventanas a mano. Por eso dejé **Master** como distribución inicial. Abrí primero el editor y después las terminales. El editor se queda a la izquierda y las terminales se van apilando a la derecha.

[![Escritorio de ambar con el fondo del puente y el notch abierto](ambar/media/overview.jpg)](ambar/media/ambar.mp4)

El reloj es la parte de la barra que más cosas hace. Un clic abre el notch, el botón del medio pausa la música y la rueda cambia el volumen. Si hacés clic derecho, vas directo a los fondos. Al abrir el notch, las ventanas quedan donde estaban.

## El tema

Dejé el puente como fondo inicial. Si querés probar los otros tres, abrí la galería con **Super + P**. También podés guardar tus imágenes en `~/Pictures/Wallpapers/`.

| [Bridge](ambar/ambar/bridge.webp) | [Dahlias](ambar/ambar/dahlias.webp) | [Ink](ambar/ambar/ink.webp) | [Crimson](ambar/ambar/crimson.webp) |
| --- | --- | --- | --- |
| ![Puente de noche](ambar/ambar/bridge.webp) | ![Dalias rojas](ambar/ambar/dahlias.webp) | ![Retrato en blanco y negro](ambar/ambar/ink.webp) | ![Ilustración sobre fondo rojo](ambar/ambar/crimson.webp) |

Por defecto, los colores cambian con el fondo. Si te gustó cómo quedó una combinación y querés conservarla, abrí los ajustes con **Super + coma** y elegí una [paleta](ambar/docs/es/palettes.md) en la página **8**. Kitty, Dolphin y Fastfetch usan esos colores también.

En la página **9** podés cambiar una sola cosa. Por ejemplo, para dejar el borde de la ventana activa de un violeta liso, poné `#bc94ff` en **Focused border** y **Gradient end**. Guardá con **Ctrl + S**. Si después te arrepentís, la **A** de cada fila vuelve a tomar el color de la paleta.

| [Ajustes de color](ambar/docs/es/customize.md#detalles) | [Menú de sesión](ambar/docs/es/desktop.md#sesión) |
| --- | --- |
| ![Colores individuales de bordes, reloj y lanzador](ambar/media/details.jpg) | ![Opciones para bloquear, salir, reiniciar o apagar](ambar/media/session.jpg) |

## Instalación

Esta primera versión, `1.0.0`, usa la configuración en Lua de Hyprland. La referencia es Hyprland 0.57.2 y Quickshell 0.3.2. La barra aparece en la pantalla principal y el teclado arranca en `us`.

Antes de instalar, guardá una copia de tus dotfiles y asegurate de que podés entrar por una consola de texto. El instalador reemplaza `~/.config/hypr/hyprland.lua`, gestiona `~/.config/ambar/` y puede modificar la configuración de Bash, Kitty y los editores. [Acá está la lista de archivos](ambar/docs/es/install.md#archivos-y-copias).

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell/ambar
```

Si ya tenés las dependencias, corré `bash install.sh --check` para revisar el plan. Si querés probar la instalación y la vuelta atrás en una carpeta temporal, usá `python3 tests/simulate.py`.

Para instalar, guardá lo que tengas abierto, salí de Hyprland y volvé a la carpeta donde está `install.sh` desde la consola. Elegí **una** opción y ejecutala con tu usuario habitual.

| Si ya tenés los paquetes | Si te faltan [paquetes](ambar/packages.txt) y tenés Arch al día |
| --- | --- |
| `bash install.sh --files-only` | `bash install.sh --packages` |

Anotá la ruta que aparece junto a **Backup**. Después elegí Hyprland al iniciar sesión o ejecutá `start-hyprland` desde la consola. Si algo falla, acá tenés [cómo recuperar tu configuración](ambar/docs/es/install.md#restaurar).

## Una vez adentro

Si te olvidás de algún atajo, **Super + F1** abre un buscador. Super es la tecla de Windows.

| Atajo | Acción |
| --- | --- |
| Super + Enter | Abrir Kitty |
| Super + D | Buscar una aplicación |
| Super + O | Abrir Dolphin |
| Super + Tab | Cambiar entre Master, Dwindle y Monocle en este espacio |
| Super + Shift + A | Abrir o cerrar el notch |
| Super + Shift + N | Ver las notificaciones |
| Super + Alt + V | Empezar o guardar una nota de voz |
| Super + Shift + R | Grabar la pantalla o una región |
| Super + Escape | Abrir el menú de sesión |

Las notas de voz quedan en `~/Music/Voice Notes/` y podés abrir esa carpeta con **Super + Alt + Shift + V**.

En la bandeja de notificaciones, **Dismiss** conserva el historial. Para vaciarlo también, elegí **Clear all → Confirm**.

## Pantalla de inicio de sesión

![Tema de SDDM con las dalias rojas y el campo de contraseña](ambar/media/login.jpg)

Para SDDM dejé las flores fijas, así que podés cambiar el fondo del escritorio sin tocar la pantalla de inicio. El tema es opcional y se instala aparte. [Acá podés probarlo antes de activarlo](ambar/docs/es/sddm.md#probar-sin-activar). Para bloquear una sesión abierta usá **Super + X**.

Las capturas y el video se hicieron con los componentes QML y datos de ejemplo. [Pruebas de esta versión y qué falta comprobar en una sesión real](ambar/docs/es/releases/1.0.0-checks.md).

[Manual](ambar/docs/es/README.md) · [Todos los atajos](ambar/docs/es/shortcuts.md) · [Problemas frecuentes](ambar/docs/es/troubleshooting.md) · [Contribuir](ambar/CONTRIBUTING.es.md) · [Cambios](ambar/CHANGELOG.es.md) · [@lmbkus](https://github.com/lmbkus)
