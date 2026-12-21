# AmbarShell

[English](README.en.md) · [Demo](ambar/media/ambar.mp4)

Configuración de Hyprland para Arch Linux con una shell hecha en Quickshell.

![Escritorio](media/overview.jpg)

El notch reúne el reproductor, el calendario y los controles del sistema. Los paneles laterales incluyen un bloc de notas, Paint y Activity. También se puede cambiar la distribución de ventanas entre Grid, Master, Dwindle y Monocle, y adaptar la paleta al fondo de pantalla.

![Bloc de notas](media/notepad.png)

## Instalación

En Arch Linux, con el sistema actualizado y Git instalado:

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
```

El instalador reemplaza la configuración de Hyprland y otros dotfiles. Hacé una copia de seguridad y revisá la lista antes de continuar.

```bash
bash install.sh --files-only
```

Guardá la ruta del respaldo y volvé a iniciar sesión en Hyprland.

## Atajos

| Teclas | Acción |
| --- | --- |
| Super + Enter | Terminal |
| Super + D | Aplicaciones |
| Super + Shift + A | Notch |
| Super + Tab | Distribución de ventanas |
| Super + Alt + → | Notepad / Paint |
| Super + Alt + ← | Activity |
| Super + P | Fondos |
| Super + , | Ajustes |
| Super + F1 | Ayuda |

[Todos los atajos](ambar/shortcuts.txt) · [Instalación y restauración](docs/es/README.md) · [SDDM](docs/es/sddm.md) · [Dependencias](packages.txt)

[Historial](CHANGELOG.md) · [Contribuir](CONTRIBUTING.md) · [Créditos](CREDITS.md)
