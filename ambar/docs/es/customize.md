[ambar](../../README.md) / [Manual](README.md) · [English](../customize.md)

# Personalizar el escritorio

Abrí **Ambar Settings** desde el engranaje, el lanzador o **Super + coma**. Usá **1–9** para cambiar de sección. **Ctrl + S** o **Save changes** guarda el borrador. Fuera de un campo de texto, **Esc**, **Cancel** o un clic afuera lo descarta. **Reset defaults** te deja revisar los valores iniciales antes de guardarlos.

| Página | Opciones |
| --- | --- |
| 1 · [Appearance](../../media/settings.jpg) | Acento de la paleta o Amber, Coral, Rose, Lilac, Sky y Mint. Forma y opacidad de los paneles |
| 2 · [Bar & clock](../../media/clock.jpg) | Reloj de 12 o 24 horas, segundos, usuario, memoria, IP y batería |
| 3 · [Notch](../../media/notch.jpg) | Página inicial, pista e indicadores de volumen y brillo. Inbox abre a la derecha |
| 4 · [Motion & power](../../media/motion.jpg) | Velocidad, transición del fondo, música animada y refresco en reposo cada 8, 15 o 30 segundos |
| 5 · [Windows](#ventanas) | Animaciones, esquinas, borde y desenfoque |
| 6 · [Notifications](#notificaciones) | Filtro, animación, cantidad de avisos, duración y texto |
| 7 · [Recording](#grabación) | Cuadros por segundo, calidad, velocidad, formato de video y de voz |
| 8 · [Palettes](palettes.md) | 64 paletas en ocho familias y color automático |
| 9 · [Details](#detalles) | Siete colores independientes |

Las preferencias se guardan en `~/.local/state/ambar/settings.json`. Consultá [todos los valores](preferences.md) para ver las opciones y sus unidades.

## Paletas y fondos

![Paletas de la familia Violet](../../media/palettes.jpg)

Con **8**, elegí una familia y una tarjeta. Mirá la barra y Settings antes de guardar. **Follow wallpaper** vuelve a tomar los colores del fondo. Para añadir imágenes, abrí **Super + Alt + P** y copiá archivos PNG, JPEG o WebP. Usá **Super + P** para buscar y **Enter** para aplicar. **Super + Ctrl + P** vuelve a Bridge. [Fondos y plantillas](themes.md).

## Detalles

![Muestras y campos de color hexadecimal](../../media/details.jpg)

1. Con **9**, elegí un violeta para **Focused border** y azul para **Gradient end**. Si querés un borde liso, usá el mismo color en ambos.
2. Elegí un gris para **Inactive border**. En **Windows**, usá 2 px de ancho. Cero oculta ambos bordes.
3. Cambiá **Workspace** para destacar el espacio actual y **Launcher** para la selección de Rofi. Usá **Ctrl + A** y escribí seis dígitos con o sin `#`, por ejemplo `#C69AFF`. Al salir de un campo incompleto se descarta ese cambio.
4. Elegí **Clock** y **Notification title**. Este último colorea el nombre de la aplicación en los avisos normales. Los urgentes conservan su color de alerta.
5. Guardá, cambiá de ventana y probá `notify-send "Estudio" "Mezcla lista"`. Los colores explícitos sobreviven a un cambio de paleta. Para recuperar el automático en una fila, elegí **A** y guardá.

## Ventanas

![Opciones de movimiento de las ventanas y espacios](../../media/windows.jpg)

**Glide** usa un zoom suave y **Spring** agrega rebote. Para los espacios elegí **Slide**, **Fade** o **Vertical**. **Off** desactiva cada animación por separado. Los espacios especiales se deslizan verticalmente cuando hay movimiento. El radio va de 0 a 22 px y el borde de 0 a 3 px. Desactivar el desenfoque conserva la transparencia. Guardar cambios de ventanas puede reiniciar distribuciones y separaciones temporales al recargar Hyprland.

## Notificaciones

![Filtro y duración de las notificaciones](../../media/notifications.jpg)

Elegí **All**, **Active** o **Recent** para el primer filtro y **Off**, **Fast** o **Smooth** para la animación. Mako muestra entre uno y tres avisos. **Show message body** controla el cuerpo del mensaje en el aviso y en la bandeja. Los títulos y el historial siguen disponibles.

## Grabación

![Formatos de voz y video](../../media/recording.jpg)

Elegí 15, 24, 30 o 60 fps, calidad **Small**, **Balanced** o **High** y contenedor **MKV** o **MP4**. **Fastest** usa ultrafast de x264. Las otras opciones dedican más CPU a comprimir. **Voice notes** cambia la próxima grabación del micrófono. FLAC conserva el audio sin pérdida. Opus usa 64 kb/s y ocupa menos espacio.

## Portátiles, teclado y bloqueo

En equipos con recursos limitados, probá desactivar el desenfoque, los segundos y la animación de música. Usá refresco de 15 segundos y grabá una región a 24 fps con Fastest.

El teclado inicial es `us`. Con **Super + Shift + E** editá `kb_layout` dentro de `input`, por ejemplo `latam` o `es` según tu teclado. Recargá con **Super + Ctrl + R** y probá en Kitty antes de bloquear. [Hypridle](../../ambar/idle.conf) pide el bloqueo a los 600 segundos y apaga la pantalla a los 720. Para cambiarlos, editá `~/.config/ambar/idle.conf` y volvé a iniciar sesión.
