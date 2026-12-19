[ambar](../../README.md) / [Manual](README.md) · [English](../preferences.md)

# Preferencias

Abrí **Super + coma**, elegí una página con **1–9** y guardá con **Ctrl + S**. **Esc** descarta el borrador. **Reset defaults** cambia el borrador y te deja revisarlo antes de guardar.

El archivo `${XDG_STATE_HOME:-$HOME/.local/state}/ambar/settings.json` aparece al guardar. [El esquema](../../ambar/preferences.py) usa comillas para los textos. Los números y booleanos van sin comillas. Consultá la [guía visual](customize.md) para ubicar cada opción.

## 1 · Appearance

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `accent` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff8e7a"`, `"#f3a5d6"`, `"#baaffe"`, `"#8ac5ff"`, `"#82dbc3"` | Acento de la interfaz. En orden, Palette, Amber, Coral, Rose, Lilac, Sky y Mint. |
| `shape` | `18` | `18`, `10`, `4` | Radio de los paneles laterales en píxeles. Round, Soft y Square. |
| `opacity` | `100` | `100`, `90`, `80` | Opacidad de los paneles laterales en porcentaje. |

## 2 · Bar & clock

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `hour12` | `false` | `false`, `true` | Usar reloj de 12 horas con AM y PM. |
| `seconds` | `false` | `false`, `true` | Mostrar los segundos. |
| `username` | `true` | `true`, `false` | Mostrar el nombre junto a la silueta de la ciudad en pantallas anchas. |
| `ram` | `true` | `true`, `false` | Mostrar el uso de RAM cuando hay espacio. |
| `address` | `true` | `true`, `false` | Mostrar IPv4 local y prefijo en la barra si caben. Super + U también la oculta en System. |
| `battery` | `true` | `true`, `false` | Mostrar el porcentaje de batería cuando se conoce. |

## 3 · Notch

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `first` | `0` | `0`, `1`, `2`, `3`, `4` | Página inicial. 0 Overview, 1 Player, 2 Wallpapers, 3 System y 4 Inbox a la derecha. |
| `track` | `true` | `true`, `false` | Mostrar la pista actual con el notch cerrado. |
| `feedback` | `1350` | `1350`, `800`, `2200`, `0` | Duración de los indicadores de volumen y brillo en ms. 0 los desactiva. |

## 4 · Motion & power

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `motion` | `360` | `360`, `220`, `520`, `0` | Transición del notch en ms. 0 la desactiva. |
| `wallMotion` | `780` | `780`, `400`, `0` | Transición del fondo en ms. 0 cambia la imagen de inmediato. |
| `pulse` | `true` | `true`, `false` | Animar las barras durante la reproducción. |
| `poll` | `8` | `8`, `15`, `30` | Intervalo en segundos para refrescar la barra en reposo. Overview, System e Inbox tienen sus propios tiempos. |

## 5 · Windows

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `windows` | `"glide"` | `"glide"`, `"spring"`, `"off"` | Animación de entrada y salida de las aplicaciones. |
| `spaces` | `"slide"` | `"slide"`, `"fade"`, `"vertical"`, `"off"` | Transición entre espacios. Los especiales se deslizan verticalmente cuando hay animación. |
| `corners` | `15` | `15`, `0`, `8`, `22` | Radio de las esquinas de las ventanas en píxeles. |
| `border` | `2` | `2`, `0`, `1`, `3` | Ancho del borde en píxeles. 0 lo oculta. |
| `blur` | `false` | `false`, `true` | Desenfoque de una pasada detrás de superficies translúcidas. |

## 6 · Notifications

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `drawerFilter` | `0` | `0`, `1`, `2` | Filtro de Inbox al abrir. 0 All, 1 Active y 2 Recent. |
| `drawerSpeed` | `320` | `320`, `190`, `0` | Duración base en ms. La apertura usa el 86 % y el cierre el 65 %. 0 evita el deslizamiento. |
| `timeout` | `5000` | `5000`, `3000`, `8000` | Duración normal de un aviso en ms. La aplicación puede pedir otra. |
| `stack` | `2` | `2`, `1`, `3` | Cantidad máxima de avisos simultáneos en Mako. |
| `preview` | `true` | `true`, `false` | Mostrar el cuerpo del mensaje en la bandeja y los avisos. El título sigue visible. |

## 7 · Recording

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `fps` | `30` | `30`, `15`, `24`, `60` | Cuadros por segundo solicitados para el próximo video. |
| `quality` | `23` | `23`, `28`, `18` | CRF de x264. 23 Balanced, 28 Small, 18 High. Un valor menor conserva más detalle. |
| `encoder` | `"ultrafast"` | `"ultrafast"`, `"superfast"`, `"veryfast"` | Velocidad de codificación x264. En orden, Fastest, Faster y Fast. |
| `container` | `"mkv"` | `"mkv"`, `"mp4"` | Contenedor del video H.264. |
| `voiceFormat` | `"flac"` | `"flac"`, `"opus"` | Formato de voz en mono a 48 kHz. |

## 8 · Palettes

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `palette` | `"auto"` | `"auto"` o un [nombre del catálogo](palettes.md#catálogo) | Seguir el fondo o mantener una paleta fija. |

## 9 · Details

Los siete campos aceptan cualquier color RGB de seis dígitos. La tabla enumera las muestras incluidas. Podés escribir el valor con o sin `#`. El editor guarda el prefijo y convierte las letras a minúscula. Usá **A** para volver al modo automático.

| Clave | Predeterminado | Valores JSON | Efecto |
| --- | --- | --- | --- |
| `focused` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Inicio del borde de la ventana activa. |
| `gradient` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Final del degradado del borde activo. |
| `unfocused` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Borde de la ventana inactiva. |
| `popup` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Nombre de la aplicación en avisos normales. |
| `clockTint` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Reloj con el notch cerrado. |
| `spaceTint` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Indicador del espacio activo. |
| `launcherTint` | `"auto"` | `"auto"`, `"#ffb460"`, `"#ff806c"`, `"#ff92bb"`, `"#bc94ff"`, `"#8baaff"`, `"#6bcfff"`, `"#68debe"`, `"#b9e38a"`, `"#e1c677"`, `"#e0e0e0"`, `"#686779"` | Selección y texto de entrada en Rofi. |

## Valores iniciales

Compará este ejemplo con tu archivo si una opción vuelve al valor inicial.

```json
{
  "palette": "auto",
  "accent": "auto",
  "shape": 18,
  "opacity": 100,
  "hour12": false,
  "seconds": false,
  "username": true,
  "ram": true,
  "address": true,
  "battery": true,
  "first": 0,
  "track": true,
  "feedback": 1350,
  "motion": 360,
  "wallMotion": 780,
  "pulse": true,
  "poll": 8,
  "windows": "glide",
  "spaces": "slide",
  "corners": 15,
  "border": 2,
  "blur": false,
  "drawerFilter": 0,
  "drawerSpeed": 320,
  "timeout": 5000,
  "stack": 2,
  "preview": true,
  "fps": 30,
  "quality": 23,
  "encoder": "ultrafast",
  "container": "mkv",
  "voiceFormat": "flac",
  "focused": "auto",
  "gradient": "auto",
  "unfocused": "auto",
  "popup": "auto",
  "clockTint": "auto",
  "spaceTint": "auto",
  "launcherTint": "auto"
}
```

## Validar sin aplicar cambios

Desde la raíz del repositorio, después de guardar una vez, ejecutá este bloque. Para probar otro archivo, cambiá la ruta de `settings`.

```bash
settings="${XDG_STATE_HOME:-$HOME/.local/state}/ambar/settings.json"
PYTHONPATH=ambar python3 -B - "$settings" <<'PY'
import json
import sys
from pathlib import Path
import preferences

data = json.loads(Path(sys.argv[1]).read_text())
preferences.validate(data, strict=True)
print("Settings OK")
PY
```

La validación estricta exige todas las claves y tipos. Al leer un archivo, ambar usa el valor inicial de cada opción inválida o ausente, ignora claves adicionales y recupera todos los valores iniciales si el archivo es ilegible.

Usá la interfaz para aplicar los cambios y regenerar la configuración de Hyprland y Mako. Si editás JSON mientras Settings está abierto, el borrador puede sobrescribir tus cambios. La IP oculta, el consentimiento del portapapeles, el fondo, la distribución temporal, la visibilidad de la barra y Quiet se manejan por separado.

[Datos locales](privacy.md) · [Generación del tema](themes.md) · [Arquitectura](architecture.md)
