[ambar](../../README.md) / [Manual](README.md) · [English](../themes.md)

# Fondos y temas

## Agregar una imagen

Abrí **Super + Alt + P** y copiá un PNG, JPEG o WebP en `~/Pictures/Wallpapers/` o en una subcarpeta. Con **Super + P** buscá por nombre, elegí con las flechas y aplicá con **Enter**. **Super + [** y **Super + ]** recorren la galería, **Super + Shift + P** elige al azar y **Super + Ctrl + P** vuelve a Bridge.

Primero aparecen los cuatro fondos incluidos y después los personales ordenados por ruta. Se omiten imágenes ilegibles o de más de 42 megapíxeles. El cargador respeta la orientación EXIF y ajusta las imágenes grandes a 3200 × 2400. Al llenar la pantalla se pueden recortar los bordes.

## Fondos incluidos

| Fondo | Imagen | Colores |
| --- | --- | --- |
| Bridge | [![bridge](../../ambar/bridge.webp)](../../ambar/bridge.webp) | [Paleta](../../ambar/preset/bridge.json) |
| Dahlias | [![dahlias](../../ambar/dahlias.webp)](../../ambar/dahlias.webp) | [Paleta](../../ambar/preset/dahlias.json) |
| Ink | [![ink](../../ambar/ink.webp)](../../ambar/ink.webp) | [Paleta](../../ambar/preset/ink.json) |
| Crimson | [![crimson](../../ambar/crimson.webp)](../../ambar/crimson.webp) | [Paleta](../../ambar/preset/crimson.json) |

Bridge es el inicial. [SDDM](sddm.md) conserva su propia copia de Dahlias. Sunset, Tokyo Night y Rambla siguen disponibles como paletas.

En modo **Follow wallpaper** se usan los colores preparados para los cuatro fondos incluidos. Para fotos personales, [theme.py](../../ambar/theme.py) toma una muestra local de 96 × 54, agrupa los tonos en 36 sectores y busca un secundario contrastante. En fotos grises reduce la saturación y elige tonos más fríos. Podés fijar [otra paleta](palettes.md) sin cambiar la foto.

Las miniaturas de 420 × 350 y los colores en caché dependen de la ruta, tamaño y fecha de modificación. Si editás solo la paleta de un fondo, cerrá la galería, mové la carpeta `cards` de [la caché](privacy.md#rutas) a otra ubicación y abrí de nuevo la galería.

## Función de cada color

La plantilla [palette.json](../../ambar/preset/palette.json) usa colores RGB de seis dígitos. Los nombres se conservan en todas las paletas.

| Clave | Sunset | Uso |
| --- | --- | --- |
| `bg` | `#191615` | Fondo principal y texto sobre selecciones claras |
| `panel` | `#312823` | Controles elevados y fondos secundarios |
| `line` | `#514039` | Separadores y bordes inactivos |
| `fg` | `#ffedd5` | Texto principal |
| `soft` | `#edcfaf` | Texto secundario |
| `dim` | `#ae9380` | Leyendas y etiquetas inactivas |
| `amber` | `#ffb460` | Acento principal, foco y selección |
| `ember` | `#ff895c` | Segundo acento y final del degradado |
| `peach` | `#ffd79b` | Realces y enlaces |
| `green` | `#bdd296` | Estado positivo |
| `gold` | `#f6ad5f` | Estado neutro |
| `coral` | `#ff7862` | Advertencias y estado crítico |
| `muted` | `#786053` | Detalles inactivos |

## Plantillas

Editá una copia del proyecto. Los archivos que están bajo `active` se regeneran. El acento fijo de la interfaz se puede elegir independientemente de la paleta de las aplicaciones.

| Origen | Salida |
| --- | --- |
| [Kitty](../../ambar/preset/kitty.conf) | `active/kitty.conf`, incluido desde [la terminal](../../ambar/kitty.conf) |
| [Rofi](../../ambar/preset/rofi.rasi) y [selectores](../../ambar/preset/picker.rasi) | Lanzador y cuadros de selección |
| [Mako](../../ambar/preset/mako) | `active/mako` con texto, duración y cantidad de avisos |
| [Hyprlock](../../ambar/preset/lock.conf) | `active/lock.conf` con la ruta del fondo |
| [Editor](../../ambar/preset/sunset.vim) | `active/sunset.vim` |
| [Generador](../../ambar/theme.py) | Colores y escritorio en Lua, paletas JSON, fondo, Fastfetch y esquema de KDE |

Para importar colores a KDE manualmente, usá [Sunset](../../themes/AmbarSunset.colors), [Tokyo Night](../../themes/AmbarTokyoNight.colors) o [Rambla](../../themes/AmbarRambla.colors). Esos archivos son independientes del esquema que ambar genera para Dolphin.

## Probar una plantilla

En `ambar/preset/mako`, probá cambiar `#@bg@f7` por `#@panel@f7`. El generador reemplaza la clave por seis dígitos de color y conserva el byte de opacidad. Mantené `@timeout@`, `@stack@` y `@body@`. En una cuenta de prueba, probá los cuatro fondos y uno personal con las vistas previas activadas y desactivadas. [Plan de pruebas](testing.md).
