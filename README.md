# AmbarShell

**Arch Linux · Hyprland · Quickshell**

[English](README.en.md) · [Documentación](docs/es/README.md) · [Atajos](ambar/shortcuts.txt) · [Demostración](ambar/media/ambar.mp4)

![AmbarShell](media/overview.jpg)

AmbarShell es una interfaz de escritorio para Hyprland, diseñada con Quickshell.

## Características

- Notch interactivo con multimedia, calendario y controles rápidos.
- Paneles laterales con Notepad, Paint y Activity.
- Diseños de ventanas Grid, Master, Dwindle y Monocle.
- Paletas dinámicas, fondos de pantalla y ajustes visuales.
- Centro de notificaciones y controles del sistema.

![Notepad](media/notepad.png)

## Instalación

Requiere Arch Linux actualizado y Git. **Realizá una copia de tus dotfiles antes de instalar.**

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
bash install.sh --files-only
```

Revisá los archivos que se reemplazarán antes de confirmar. Conservá la ruta del respaldo, cerrá sesión y seleccioná Hyprland.

## Atajos principales

| Acción | Atajo |
| --- | --- |
| Terminal | Super + Enter |
| Aplicaciones | Super + D |
| Notch | Super + Shift + A |
| Notepad / Paint | Super + Alt + → |
| Activity | Super + Alt + ← |
| Fondos | Super + P |
| Ajustes | Super + , |
| Ayuda | Super + F1 |

## Documentación

[Instalación, actualización y restauración](docs/es/README.md) · [SDDM opcional](docs/es/sddm.md) · [Dependencias](packages.txt)

[Historial](CHANGELOG.md) · [Contribuir](CONTRIBUTING.md) · [Créditos](CREDITS.md)
