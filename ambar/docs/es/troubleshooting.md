[ambar](../../README.md) / [Manual](README.md) · [English](../troubleshooting.md)

# Solución de problemas

## Dos carpetas de configuración

Revisá qué directorio usaba Hyprland y los destinos `Preserve` y `Move` del instalador. Conservá ambas copias. [Cómo interpretar el plan](install.md#leer-el-plan).

## Falta la barra

Probá **Super + Shift + B** si estaba oculta. Revisá el error antes de usar **Super + Alt + A**, que reinicia la interfaz y reemplaza el registro.

```bash
hyprctl configerrors
quickshell -V
tail -60 "${XDG_STATE_HOME:-$HOME/.local/state}/ambar/shell.log"
```

Leé el último `caused by`. Confirmá que `shell.qml`, `Surface.qml`, `Wallpaper.qml`, `Drawer.qml` y `Settings.qml` estén en la misma carpeta respetando las mayúsculas. Con estos comandos podés probar la instancia instalada en primer plano dentro de Hyprland.

```bash
ui="${XDG_CONFIG_HOME:-$HOME/.config}/ambar/ui/shell.qml"
quickshell -p "$ui" kill
quickshell -p "$ui"
```

Si el error menciona el controlador gráfico, probá `QT_QUICK_BACKEND=software quickshell -p "$ui"` una vez. Detené la instancia en primer plano con **Ctrl + C** antes de reiniciarla con el atajo.

## No inicia la sesión

Entrá por **Ctrl + Alt + F3** con la misma cuenta. Revisá la configuración instalada.

```bash
Hyprland --verify-config -c "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"
```

Si el problema comenzó al cambiar el gestor de acceso, [recuperá el tema de SDDM](sddm.md#volver-al-tema-anterior). Si necesitás recuperar el escritorio anterior, [restaurá la copia](install.md#restaurar). Conservá la carpeta hasta comprobar el acceso.

## Colores, movimiento y ventanas

Si cambiaste la imagen y los colores quedaron iguales, elegí **Palettes → Follow wallpaper** y guardá. Revisá **Details** si hay colores fijos. Si falta la paleta generada, este comando vuelve a Bridge.

```bash
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/control.py" reset
```

Para saltos en las animaciones, probá **Glide**, desenfoque desactivado, **Fade** y animación de música desactivada. Cambiá una opción por vez. Si solo ves una ventana, comprobá si la distribución es Monocle. Elegí Master con **Super + Tab** y pulsá **Super + Ctrl + T** en la ventana que cubre a las demás. [Inspeccionar una ventana](tiling.md#inspeccionar-una-ventana).

## Notificaciones

Enviá una prueba y abrí **Super + Shift + N → All**. Revisá la salida localmente porque puede incluir avisos privados.

```bash
notify-send 'Ambar' 'Test notification'
makoctl mode
makoctl list
```

**Super + Shift + D** alterna Quiet. Comprobá que un solo servicio gestione los avisos. Si Mako arrancó por separado, puede estar usando otra configuración. ambar inicia Mako con `active/mako`.

## Grabación

```bash
command -v wf-recorder slurp ffprobe pactl
hyprctl monitors
pactl get-default-sink
pactl list short sources
tail -40 "${XDG_STATE_HOME:-$HOME/.local/state}/ambar/recorder.log"
```

- **Sin video.** Probá **Screen → Silent** en una pantalla activa. Para **Region** seleccioná un rectángulo dentro de una sola pantalla, a 24 fps con Fastest.
- **Sin sonido del sistema.** Buscá la fuente `.monitor` de la salida predeterminada. Verificá PipeWire, WirePlumber y PipeWire Pulse.
- **Sin voz.** Ejecutá `pactl get-default-source` y elegí una entrada física con **Super + Alt + I**. Verificá el silencio y la ganancia. Revisá `ffmpeg -devices` para comprobar la entrada Pulse y consultá `~/.local/state/ambar/voice.log`.
- **Sin aviso de guardado.** Revisá Quiet, la carpeta de destino y el registro. Esperá a que termine la codificación antes de salir.

## Otros síntomas

| Síntoma | Primera comprobación |
| --- | --- |
| Ajustes que vuelven al valor inicial | Permisos y espacio en `~/.local/state/ambar`. Iniciá una sesión nueva |
| Iconos vacíos | `fc-match "JetBrainsMono Nerd Font"`, `fc-match Inter` y Papirus Dark |
| Wi-Fi sin servicio | `systemctl is-active NetworkManager iwd` y el gestor que ya usabas |
| Batería desconocida | `ls /sys/class/power_supply`. Se omiten periféricos |
| Falta la dirección local | **Super + U** y System. La barra se compacta en pantallas angostas |
| Sin volumen o brillo | `wpctl status` y `brightnessctl -l` |
| Aplicaciones con colores viejos | **Ctrl + Shift + F5** en Kitty, enfocá el editor y [probá Dolphin](apps.md#verificar-dolphin-de-tres-maneras) |
| Neovim conserva otro tema | `nvim -u ~/.config/ambar/init.lua` |
| Faltan atajos en Bash | `type ambar-menu` en una terminal nueva, la inclusión en `~/.bashrc` y los atajos de Readline |

Si persiste el problema, incluí los pasos, versiones y el primer error relevante en el [informe](../../CONTRIBUTING.es.md). Quitá los datos personales.
