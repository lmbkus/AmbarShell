[ambar](../../README.md) / [Manual](README.md) · [English](../architecture.md)

# Cómo funciona ambar

Hyprland organiza las ventanas, Quickshell dibuja los paneles y el fondo, Python consulta el sistema y genera archivos, y Bash aporta el prompt y el menú.

## Inicio de sesión

1. [install.py](../../install.py) guarda una copia, prepara el directorio del escritorio, resuelve la ruta de `idle.conf`, genera el tema, valida Lua y deja `restore.py` junto al archivo `backup`.
2. [hyprland.lua](../../hyprland.lua) carga `active/colors.lua` y `active/desktop.lua`. Configura pantallas, teclado, animaciones, reglas y atajos.
3. El evento `hyprland.start` llama a [control.py](../../ambar/control.py) con `start`. Exporta variables de sesión para D-Bus, inicia Quickshell, solicita el agente Polkit e inicia Mako e Hypridle si faltan. Reactiva el historial del portapapeles cuando hay consentimiento.
4. [shell.qml](../../ambar/ui/shell.qml) ejecuta `status.py --stream` y pide `init`. Conecta el espacio actual, MPRIS, PipeWire y el reloj. Las acciones entran por Lua, Bash o [IPC](commands.md#ipc-de-quickshell).

**Super + Ctrl + R** recarga Hyprland. **Super + Alt + A** reinicia Quickshell y reemplaza el registro. Una sesión nueva vuelve a ejecutar toda la secuencia.

## Capas y foco

| Componente | Comportamiento |
| --- | --- |
| [Wallpaper.qml](../../ambar/ui/Wallpaper.qml) | Fondo por pantalla, sin entrada. Alterna dos imágenes de carga asíncrona |
| [Surface.qml](../../ambar/ui/Surface.qml) | Barra, reloj y cuatro páginas del notch |
| [Drawer.qml](../../ambar/ui/Drawer.qml) | Bandeja derecha de 338 píxeles lógicos, con márgenes superior de 52 e inferior de 11 |
| [Settings.qml](../../ambar/ui/Settings.qml) | Crea el editor al abrirlo y captura el teclado durante la edición |
| [Session.qml](../../ambar/ui/Session.qml) | Se carga al abrir el menú y emite la acción elegida |
| [Main.qml](../../sddm/ambar/Main.qml) | Pantalla de acceso independiente que SDDM carga con su propia imagen |

La superficie superior mide 376 píxeles lógicos de alto. Reserva 46 mientras está visible. Cerrada recibe entrada solo en esos 46. Al abrirse pide foco y amplía la región de entrada. Una misma animación desplaza el notch y los elementos laterales. Al invertirla, continúa desde la posición actual. Hay diseños más compactos por debajo de 1270 y 1000 píxeles lógicos.

La bandeja captura el teclado. La apertura usa el 86 % de la duración configurada y el cierre el 65 %. Hyprland omite su propia animación de capa en estas superficies. La inhibición de inactividad depende de que la barra esté visible.

## Estado y consumo

[status.py](../../ambar/status.py) recibe una solicitud por línea y devuelve pares JSON con el nombre de la solicitud y los campos que cambiaron. Normalmente omite las muestras idénticas. Los avisos de volumen o brillo pueden repetirse en los límites. El sufijo `native` indica lectura de volumen directamente desde PipeWire.

| Contexto | Frecuencia |
| --- | --- |
| Barra visible en reposo | Cada 8, 15 o 30 segundos |
| Overview y System | Al entrar y cada 4 segundos |
| Inbox | Cada 3 segundos |
| Barra oculta | Muestreo periódico pausado |
| Player con reproductor | Posición cada segundo |
| Reloj | Cada minuto salvo al mostrar segundos o grabar |
| Volumen y brillo | Agrupación de avisos durante 75 ms |

La batería se obtiene de las fuentes de energía del sistema. Se descartan periféricos. La RAM usada se calcula con `MemTotal` menos `MemAvailable`. Para IPv4 se prioriza una interfaz con enlace y métrica baja en la ruta predeterminada. Una red solo IPv6 puede mostrar **No IPv4**.

## Ajustes y generación del tema

[preferences.py](../../ambar/preferences.py) valida el borrador completo. Comparte el bloqueo `.write` con [theme.py](../../ambar/theme.py). Las vistas previas permanecen en memoria. Al guardar, prepara los archivos, actualiza los que cambiaron y reemplaza las preferencias. Si falla la escritura, recupera las plantillas anteriores. Las recargas ocurren después y pueden requerir una sesión nueva si fallan.

Durante las transiciones se pausa el muestreo periódico. La galería recibe una tarjeta JSON por imagen, muestra primero tres y luego grupos de hasta 64 con un temporizador de 140 ms. Al salir de la galería durante 380 ms se cancela el escaneo pendiente.

Al cambiar el fondo se crea un directorio `.theme-*`, se intercambia el enlace `active` y se retira la generación anterior. `wall-colors.json` conserva el muestreo para volver al modo automático. `borders.json` y `colors.lua` aportan los mismos colores para actualizar en vivo y al iniciar. También se generan Fastfetch y el esquema de KDE. El controlador intenta actualizar los bordes, recurre a una recarga de Hyprland si falla, refresca Quickshell y solicita recargas a Mako y Kitty.

## Avisos y grabadoras

Mako gestiona los avisos. El lector normaliza JSON, elimina el marcado y limita el texto. La bandeja filtra localmente y usa `makoctl` para las acciones. `forget` descarta la copia de la interfaz. [picker.py](../../ambar/picker.py) obtiene de Rofi el índice elegido y [connections.py](../../ambar/connections.py) selecciona el servicio de red.

[recorder.py](../../ambar/recorder.py) reserva un bloqueo para video y usa wf-recorder con libx264 y yuv420p. Un canal FIFO privado recibe la señal de parada. SIGINT permite cerrar el contenedor. Se exige una salida correcta y una pista de video detectada por ffprobe. La voz tiene bloqueo, canal, temporizador y ruta propios. FFmpeg usa la entrada Pulse predeterminada y ffprobe comprueba duración positiva. Pueden convivir una nota y un video. Reproducí los resultados para evaluar movimiento, encuadre y sonido.

[Mapa de archivos](../../CONTRIBUTING.es.md) · [Comandos](commands.md) · [Privacidad](privacy.md)
