[ambar](../../README.md) / [Manual](README.md) · [English](../desktop.md)

# Uso diario

[Notch](#el-notch) · [Notificaciones](#notificaciones) · [Voz](#notas-de-voz) · [Video](#grabar-la-pantalla) · [Sesión](#sesión)

## El notch

Hacé clic en el reloj o pulsá **Super + Shift + A**. **Tab** recorre las cuatro páginas. Fuera de la galería, las flechas izquierda y derecha cambian de página y **Espacio** pausa o reanuda la música. **Esc** o un clic afuera cierra el panel.

| Control | Acciones |
| --- | --- |
| Reloj | Clic para abrir, derecho para fondos, central para reproducción y rueda para ajustar el volumen |
| Silueta de la ciudad | Clic para programas, derecho para ayuda y central para fondos |
| Espacios | Clic en el número para ir al espacio. Un punto lleno indica otro espacio ocupado |
| Distribución | Alternar Master, Dwindle y Monocle |
| Dirección local | Clic para Wi-Fi y derecho para ocultar o mostrar la IP |
| Altavoz | Clic para silenciar, rueda para volumen, derecho para elegir salida y central para micrófono |
| Campana y engranaje | Abrir la bandeja o los [ajustes](customize.md) |

**Overview** reúne la fecha, el brillo, el volumen, las acciones rápidas, las grabadoras y el bloqueo. **Player** sigue un reproductor MPRIS y permite avanzar si es compatible. **Wallpapers** busca por nombre. **System** muestra la batería, el tiempo de actividad, la memoria y la dirección IPv4 local.

| Player | System |
| --- | --- |
| ![Reproductor con barra de progreso](../../media/player.jpg) | ![Datos del equipo y controles](../../media/system.jpg) |

## Notificaciones

![Bandeja derecha con avisos](../../media/inbox.jpg)

Abrí **Super + Shift + N**. La bandeja consulta Mako cada tres segundos. Filtrá por **All**, **Active** o **Recent**. Un clic en un aviso activo ejecuta su acción si existe. **×** descarta uno, **Dismiss** descarta los activos y **Restore** recupera el último.

**Clear all → Confirm** vacía ambas listas incluso si estás viendo solo los avisos activos. Tenés 3,5 segundos para confirmar. También podés pulsar **Ctrl + Supr** dos veces. **Esc** o cerrar la bandeja cancela la confirmación. Esperá al próximo refresco para ver el resultado.

**Quiet** o **Super + Shift + D** silencia los avisos emergentes. Mako conserva hasta 24 recientes. De forma predeterminada aparecen dos a la vez. Los de prioridad baja duran 3,5 segundos, los normales cinco y los críticos quedan visibles. [Configurar avisos](customize.md#notificaciones).

## Notas de voz

![Grabación del micrófono en Overview](../../media/voice.jpg)

1. Elegí el micrófono con **Super + Alt + I**. Revisá el nivel en **System → Audio** y el silencio con **Super + Alt + M**.
2. Elegí **Overview → Voice** o pulsá **Super + Alt + V**. Si cerrás el notch, aparecen **MIC** y el tiempo transcurrido.
3. Hablá unos segundos. Pulsá el mismo atajo o **Save** una vez y esperá el aviso de guardado.
4. **Super + Alt + Shift + V** abre `~/Music/Voice Notes/`. Reproducí la última nota. Elegí FLAC u Opus en **Settings → Recording → Voice notes**. Ambos usan un canal a 48 kHz.

El micrófono y el video se guardan por separado. Si ambos están activos, el notch muestra **REC + MIC** y el tiempo de voz. Detené las dos grabaciones antes de salir. Si falta el contador, consultá [el diagnóstico de audio](troubleshooting.md#grabación).

## Grabar la pantalla

1. Enfocá la pantalla que querés capturar. Usá **Super + Shift + R**, **Overview → Record** o **R** en `ambar-menu`.
2. Elegí **Screen** o **Region** junto con **Silent** o **System audio**. Para una región, arrastrá dentro de una pantalla. **Esc** cancela.
3. Revisá el indicador **REC**. Pulsá **Super + Alt + R**, repetí el atajo de inicio o hacé clic en **Stop**.
4. Esperá el aviso. Abrí `~/Videos/Recordings/` con **Super + Ctrl + Shift + R**.

| Durante la captura | Guardar |
| --- | --- |
| ![Duración del video en la barra](../../media/recorder.jpg) | ![Botón Stop en Overview](../../media/stop.jpg) |

Se admite una captura de video a la vez. Las regiones se redondean hacia abajo a dimensiones pares. **System audio** toma el monitor de la salida predeterminada e incluye otras aplicaciones que estén sonando. Si falta ese monitor, se cancela la captura. El valor inicial es MKV con H.264 a 30 fps. [Cambiar formato y calidad](customize.md#grabación).

## Capturas de imagen

**Print** captura el escritorio, **Alt + Print** la ventana activa y **Super + Shift + S** una región. El PNG queda en el portapapeles y en `~/Pictures/Screenshots/`. Abrí la carpeta con **Super + Shift + O**. **Super + F6** copia un color.

## Portapapeles

El historial viene desactivado. Con **Super + Shift + V**, elegí **Save text** o **Save text and images**. Copiá algo, abrí el selector, escribí para filtrar y pulsá **Enter** para copiar la fila. Pegala en la aplicación de destino. **Alt + D** borra una entrada. **Super + Ctrl + V** permite detener el guardado y borrar el historial. [Dónde se guardan los datos](privacy.md).

## Sesión

![Menú de sesión sobre Bridge](../../media/session.jpg)

**Super + Escape** abre el menú en **Lock**. **Super + Ctrl + Q** lo abre en **Log out**. Movete con las flechas o **Tab** y elegí con **Enter** o **Espacio**. El bloqueo es inmediato. Salir, reiniciar y apagar requieren repetir la selección en seis segundos. Mover el foco cancela la confirmación. **Esc** primero cancela y después cierra. Si una grabadora sigue ocupada, se cancela la salida.

Para una presentación usá **System → Keep awake** o **Super + Alt + K**. El botón muestra **Awake**. Desactivalo al terminar. Depende del compositor, se suspende al ocultar la barra y se restablece al reiniciar Quickshell. **Super + X** sigue bloqueando la sesión.

[Ventanas y espacios](tiling.md) · [Aplicaciones y proyectos](apps.md) · [Atajos](shortcuts.md)
