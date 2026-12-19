[ambar](README.md) · [English](CONTRIBUTING.md)

# Contribuir a ambar

Trabajá en una copia del proyecto separada de tu escritorio instalado. Probá los cambios en una cuenta de prueba antes de reemplazar archivos personales.

## Mapa del proyecto

| Área | Archivos |
| --- | --- |
| Inicio, atajos, gestos y animaciones | [hyprland.lua](hyprland.lua) |
| Sesión, IPC y temporizadores | [shell.qml](ambar/ui/shell.qml) |
| Barra, reloj y notch | [Surface.qml](ambar/ui/Surface.qml) |
| Notificaciones | [Drawer.qml](ambar/ui/Drawer.qml) · [Mako](ambar/preset/mako) |
| Ajustes y valores válidos | [Settings.qml](ambar/ui/Settings.qml) · [preferences.py](ambar/preferences.py) |
| Generación del tema | [theme.py](ambar/theme.py) · [Plantillas](ambar/preset) |
| Acciones y datos del sistema | [control.py](ambar/control.py) · [status.py](ambar/status.py) |
| Grabación, red y selectores | [recorder.py](ambar/recorder.py) · [connections.py](ambar/connections.py) · [picker.py](ambar/picker.py) |
| Instalación y restauración | [install.py](install.py) · [packages.txt](packages.txt) |

## Ejecutar las pruebas

Desde la raíz del proyecto usá Linux, Python 3.12 o posterior y Lua 5.4. Las pruebas de Qt se ejecutan fuera de pantalla. Para el audio sintético necesitás FFmpeg con ffprobe.

```bash
python3 -m venv .venv
.venv/bin/python -m pip install Pillow 'PySide6-Essentials>=6.9,<7'
PYTHONPATH=ambar .venv/bin/python -B -m unittest discover -v -s tests
bash -n install.sh
bash -n ambar/menu.bash
bash -n ambar/prompt.bash
luac -p hyprland.lua
luac -p ambar/init.lua
lua tests/layout.lua
```

Con las dependencias del escritorio disponibles, probá `python3 tests/simulate.py` en un entorno temporal y `bash install.sh --check` en Arch. La prueba automática de instalación de paquetes usa comandos simulados. Revisá el flujo de integración (`.github/workflows/checks.yml`) y [la lista de comprobación en el escritorio](docs/es/testing.md#pruebas-en-el-escritorio).

## Antes de proponer un cambio

- Incluí pasos para reproducir el problema, el resultado esperado y lo que verificaste. Para cambios visibles, agregá una captura con datos de ejemplo, resolución y escala.
- Si agregás un atajo, actualizá [la lista del escritorio](ambar/shortcuts.txt), el [manual en español](docs/es/shortcuts.md) y [su versión en inglés](docs/shortcuts.md).
- Para una preferencia nueva, sincronizá esquema, opciones QML, [referencia](docs/es/preferences.md) y ejemplo JSON. Verificá que sobreviva a un cambio de fondo.
- Mantené las [acciones](docs/es/commands.md), [dependencias](docs/es/dependencies.md) y sus versiones en inglés al día. Usá enlaces relativos y texto alternativo en imágenes.
- Para una publicación revisá [VERSION](VERSION), los metadatos de SDDM, las dos portadas, los historiales y las notas de versión.
- Dejá fuera datos de sesión, registros, copias, credenciales e historial del portapapeles. [Privacidad](docs/es/privacy.md).

Contá qué pruebas ejecutaste y cuáles quedan pendientes en una sesión real.
