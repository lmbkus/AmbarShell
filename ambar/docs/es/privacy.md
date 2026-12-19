[ambar](../../README.md) / [Manual](README.md) · [English](../privacy.md)

# Privacidad y datos locales

## Antes de compartir pantalla

1. Usá **Super + U** y verificá que System muestre **Private**. Ocultar la etiqueta en Settings afecta solo la barra. La conexión sigue igual.
2. Activá **Quiet** y, si corresponde, desactivá **Show message body**. El título, la aplicación y los recientes pueden revelar datos.
3. Revisá terminales, ramas de Git, rutas, títulos, redes Wi-Fi, música y proyectos visibles.
4. Elegí una región y **Silent** cuando quieras excluir el sonido de otras aplicaciones. Si ocultás la barra también ocultás los indicadores.
5. Detené el video con **Super + Alt + R** y la voz con **Super + Alt + V** si está activa. Esperá el aviso y reproducí los archivos antes de compartirlos.

## Historial y conexiones

El historial del portapapeles empieza desactivado. Con autorización, `wl-paste` pasa texto o texto e imágenes a cliphist. Se guardan hasta 80 entradas en disco y podrían incluir datos sensibles. **Super + Shift + V** abre el selector y **Alt + D** quita una entrada. **Super + Ctrl + V** pide confirmación para detener el guardado y borrar el historial. Permanecen el portapapeles actual, las capturas en disco y otros gestores. Para pasar de imágenes y texto a solo texto, borrá el historial y volvé a elegir **Save text**.

Al cerrar Inbox, la interfaz descarta su copia. Mako puede conservar mensajes recientes incluso con Quiet o sin vistas previas. **Clear all → Confirm** vacía activos y recientes.

El selector de Wi-Fi usa el modo de contraseña de Rofi. NetworkManager recibe el texto por la entrada estándar de `nmcli --ask`. iwd usa un agente temporal de D-Bus. El gestor elegido conserva sus perfiles.

## Rutas

Cuando corresponde, se respetan `XDG_CONFIG_HOME`, `XDG_STATE_HOME`, `XDG_CACHE_HOME` y `XDG_DATA_HOME`. Las carpetas de medios se llaman literalmente Music, Pictures y Videos.

| Ruta habitual | Contenido |
| --- | --- |
| `~/.config/hypr/hyprland.lua` | Configuración activa y atajos |
| `~/.config/ambar/` | Interfaz, utilidades, plantillas, recuperación y ruta de la copia |
| `~/.config/ambar/active` | Enlace a `.theme-*` con la ruta de origen y una copia del fondo |
| `~/.local/share/applications/` | Entradas de Dolphin, Ambar Files y Ambar Settings |
| `~/.local/state/ambar/settings.json` | Preferencias guardadas |
| `~/.local/state/ambar/private` | Su presencia oculta la IP en la interfaz |
| `~/.local/state/ambar/history` y `images` | Consentimiento para reanudar el historial |
| `~/.local/state/ambar/clips.db` | Historial del portapapeles |
| `~/.local/state/ambar/shell.log` | Inicio y errores de la interfaz. Se reemplaza al reiniciar la barra |
| `~/Music/Voice Notes/` | Notas de voz |
| `~/.local/state/ambar/voice.log` | Registro de la última grabación de micrófono |
| `~/.local/state/ambar/recorder.log` | Registro de la última grabación de video |
| `~/.local/state/ambar/<timestamp>-<suffix>/` | Inventario y archivos de la copia |
| `~/.cache/ambar/cards/` | Miniaturas JPEG y colores JSON. Pueden quedar después de borrar la imagen original |
| `$XDG_RUNTIME_DIR/ambar/` | Bloqueos de grabación y canal temporal de parada. Ruta alternativa bajo `/run/user/<uid>` |
| `~/Pictures/Wallpapers/` | Fondos personales y subcarpetas |
| `~/Pictures/Screenshots/` | Imágenes PNG |
| `~/Videos/Recordings/` | Videos MKV o MP4 |
| `~/notes.md` y `~/Projects/` | Notas y proyectos propios |

[Restaurar una copia](install.md#restaurar) deja los medios, los paquetes, las preferencias y la caché en su lugar. Si querés desactivar el historial, hacelo antes de restaurar.

## Acceso y bloqueo

La vista previa de SDDM se prueba con datos ficticios. Hyprlock muestra el nombre de la cuenta y el fondo oscurecido. Verificá tu teclado antes de probar **Super + X**. Hypridle solicita el bloqueo a los diez minutos y apaga la pantalla a los doce. Detené las grabaciones y esperá a que se guarden antes de suspender.

## Qué publicar en GitHub

Usá la carpeta fuente del proyecto. Dejá fuera la configuración instalada, el estado local, credenciales, perfiles de red, fotos personales, grabaciones privadas, historial, registros y copias. Revisá las imágenes y el video de ejemplo que vas a compartir. [Las exclusiones de Git](../../.gitignore) cubren varios archivos generados. Comprobá igualmente lo que preparaste con `git diff --cached --stat`.
