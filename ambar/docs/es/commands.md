[ambar](../../README.md) / [Manual](README.md) · [English](../commands.md)

# Comandos e IPC

Abrí Bash en la sesión de Hyprland instalada. Definí esta función para la terminal actual.

```bash
base="${XDG_CONFIG_HOME:-$HOME/.config}/ambar"
ambarctl() {
    python3 "$base/control.py" "$@"
}
```

`ambarctl help` abre la búsqueda de atajos. `ambar` muestra información del sistema. Podés llamar directamente a `python3 "$base/control.py" ACCIÓN`. Usá comillas en rutas con espacios. Ejecutá cada ejemplo por separado.

```bash
ambarctl settings
ambarctl volume 35
ambarctl light 50
ambarctl choose "$base/bridge.webp"
ambarctl session
```

El controlador recibe una acción con sus argumentos. Si la acción es desconocida devuelve un error. Algunas aplicaciones se abren en otro proceso, así que verificá también que aparezca la ventana.

## Interfaz y navegación

| Acción | Resultado |
| --- | --- |
| `center` | Alternar la página inicial del notch o cerrar Inbox si está abierta |
| `overview`, `player`, `gallery`, `system` | Abrir o cerrar una página concreta del notch |
| `inbox` | Alternar la bandeja de la derecha |
| `settings` | Abrir o cerrar los ajustes |
| `bar` | Mostrar u ocultar la barra y cerrar los paneles |
| `actions`, `help` | Abrir el menú de acciones o buscar atajos |
| `layout` | Cambiar la distribución del espacio actual mediante Lua |
| `switch` | Elegir una ventana de un espacio numerado |
| `privacy` | Ocultar o mostrar la IP en la barra y en System |
| `battery` | Enviar el estado de la batería como aviso |
| `timer` | Elegir un tiempo de concentración. La terminal espera hasta el final |

## Aplicaciones y carpetas

| Acción | Resultado |
| --- | --- |
| `term`, `rescue` | Abrir Kitty o Foot |
| `edit`, `config` | Abrir Neovim o editar la configuración Lua instalada |
| `notes`, `monitor` | Abrir `~/notes.md` o btop en ventanas normales de Kitty |
| `project`, `session` | Elegir un proyecto para Kitty o para Neovim y Kitty |
| `apps`, `run` | Iniciar Rofi en modo de aplicaciones o comandos |
| `browser`, `files` | Abrir Firefox o Dolphin en la carpeta personal |
| `audio-input`, `audio-output` | Elegir micrófono o salida predeterminada mediante pactl |
| `network`, `audio` | Abrir el selector Wi-Fi o el mezclador |
| `folder`, `captures`, `recordings` | Crear si hace falta y abrir la carpeta de fondos, capturas o grabaciones |

## Fondos, multimedia y dispositivos

| Acción | Resultado |
| --- | --- |
| `next`, `previous`, `random` | Elegir otro fondo de la galería |
| `reset` | Restaurar Bridge y conservar las preferencias |
| `choose` y una ruta absoluta | Aplicar un fondo incluido o una imagen compatible en `~/Pictures/Wallpapers` |
| `play`, `prev-track`, `next-track` | Alternar reproducción, ir a la pista anterior o pasar a la siguiente |
| `volume` y un entero | Fijar el volumen de salida entre 0 y 100 % |
| `up`, `down` | Cambiar el volumen en cinco puntos |
| `mute`, `mic` | Silenciar o reactivar la salida o la entrada predeterminada |
| `light` y un entero | Fijar el brillo entre 3 y 100 % |
| `brighter`, `darker` | Cambiar el brillo un 5 % |

## Capturas, portapapeles y avisos

| Acción | Resultado |
| --- | --- |
| `screen`, `window`, `region` | Guardar el escritorio, la ventana o una región en PNG y copiar al portapapeles |
| `pick-color` | Elegir y copiar un color de pantalla |
| `record` | Abrir el selector de grabación o detener el video. El proceso inicial sigue abierto mientras graba |
| `voice` | Iniciar o guardar una nota de voz. El proceso inicial espera hasta que termines |
| `voice-notes` | Abrir la carpeta de notas FLAC u Opus |
| `clear-notices` | Borrar avisos activos y recientes de inmediato. La bandeja sí pide confirmación |
| `record-stop` | Solicitar el fin de la grabación de pantalla. Esperá el aviso de guardado |
| `paste` | Pedir consentimiento o copiar una entrada del historial para pegarla manualmente |
| `clear` | Pedir confirmación, detener la captura del portapapeles y borrar su historial |
| `quiet` | Alternar el modo silencioso de Mako |
| `open-note` y un identificador | Ejecutar la acción predeterminada del aviso activo |
| `dismiss-note` y un identificador | Descartar el aviso activo |
| `dismiss-all`, `restore-note` | Descartar todos los activos o recuperar el último |

Los identificadores de avisos son enteros positivos de hasta diez dígitos. `makoctl list` muestra los activos y puede exponer mensajes privados.

## Sesión

| Acción | Resultado |
| --- | --- |
| `start` | Inicializar la sesión una vez al arrancar Hyprland |
| `restart` | Reiniciar la instancia de Quickshell con un registro nuevo |
| `reload` | Recargar Hyprland y actualizar la distribución y el fondo |
| `lock` | Pedir que terminen las grabaciones e iniciar Hyprlock si hace falta |
| `logout` | Pedir confirmación para salir de Hyprland |
| `awake` | Alternar Keep awake con la barra visible |
| `session-confirm` | Acción interna del menú que ejecuta bloqueo, salida, reinicio o apagado sin una segunda consulta |
| `power` | Abrir el menú de sesión. Esc cancela. Salir, reiniciar y apagar requieren confirmación |

Guardá tu trabajo y revisá las grabaciones antes de salir.

## IPC de Quickshell

Con la interfaz en ejecución, [shell.qml](../../ambar/ui/shell.qml) expone el destino `ambar`. Usá la variable `base` del primer ejemplo.

```bash
quickshell -p "$base/ui/shell.qml" ipc call ambar toggle 0
quickshell -p "$base/ui/shell.qml" ipc call ambar refresh status
```

| Método | Argumentos | Efecto |
| --- | --- | --- |
| `toggle` | Página entera | 0 Overview, 1 Player, 2 Wallpapers, 3 System, 4 Inbox, 5 página inicial |
| `settings` | Ninguno | Abrir o cerrar los ajustes |
| `session` | Selección entera | Abrir el menú en Lock (0) o Log out (1) |
| `awake` | Ninguno | Alternar Keep awake |
| `bar` | Ninguno | Mostrar u ocultar la barra |
| `refresh` | `status`, `light` o `volume` | Refrescar datos o mostrar un indicador |
| `layout` | ID de espacio y nombre | Actualizar la etiqueta y consultar los espacios |
| `wallpaper` | Ninguno | Leer el tema sin borrar las distribuciones guardadas en memoria |
| `reset` | Ninguno | Descartar etiquetas y consultar espacios y tema |

El controlador recibe `layout NOMBRE ID` desde Lua e invierte el orden para IPC. Usá `ambarctl layout` sin argumentos para cambiar de distribución. El método IPC `reset` refresca datos. La acción `ambarctl reset` restaura Bridge.

## Consultar el estado

```bash
python3 "$base/status.py" | python3 -m json.tool
```

El resultado puede incluir equipo, usuario, IP y rutas privadas. Revisalo localmente. [Arquitectura](architecture.md) · [Controlador](../../ambar/control.py) · [Privacidad](privacy.md)
