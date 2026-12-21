# Ambar

**Arch Linux · Hyprland · Quickshell** &nbsp; [English](README.en.md) · [Guía de instalación](docs/es/README.md) · [Atajos](ambar/shortcuts.txt)

![Escritorio de Ambar con el calendario abierto](media/overview.jpg)

En una pantalla de 1024 × 768 se nota cada barra que queda abierta. Por eso junté la música, el calendario y los controles rápidos en el reloj de arriba, y dejé los bordes para las cosas que uso de a ratos.

Cuando programo, abro el editor y dos terminales. **Grid** deja el editor a la izquierda y apila las terminales a la derecha. Si abro una cuarta ventana, las cuatro pasan a ocupar el mismo espacio. Con **Super + Tab** puedo pasar a Master, Dwindle o Monocle.

## Una vuelta por el escritorio

| Para… | Usá |
| --- | --- |
| Abrir una terminal o buscar una aplicación | **Super + Enter** o **Super + D** |
| Ver qué está sonando | **Super + Y** |
| Consultar el calendario | **Super + F7** |
| Anotar algo o dibujar | **Super + Alt + ←** |
| Revisar procesos y aplicaciones de inicio | **Super + Alt + →** |
| Cambiar el fondo | **Super + P** |
| Elegir una paleta o ajustar los bordes | **Super + ,** |
| Buscar un atajo | **Super + F1** |

El bloc de la izquierda guarda lo que escribís mientras la shell sigue abierta. Podés pasar a Paint, cerrar el panel y volver al texto. Si querés conservarlo después de cerrar sesión, usá el botón de copiar.

[![Vista previa del bloc de notas con la paleta del puente](media/notepad.png)](media/notepad.png)

El color de los laterales sigue la paleta activa. Podés dejar que cambie con el fondo o elegir una combinación fija en Ajustes. Estos son los cuatro fondos que vienen con Ambar.

| [Bridge](ambar/bridge.webp) | [Dahlias](ambar/dahlias.webp) | [Ink](ambar/ink.webp) | [Crimson](ambar/crimson.webp) |
| --- | --- | --- | --- |
| ![Puente de noche](ambar/bridge.webp) | ![Dalias rojas](ambar/dahlias.webp) | ![Retrato en blanco y negro](ambar/ink.webp) | ![Ilustración sobre rojo](ambar/crimson.webp) |

## Instalación en Arch Linux

**Hacé una copia de tus dotfiles antes de empezar.** La instalación completa reemplaza la configuración de Hyprland y modifica archivos de Bash, Kitty, Vim y Neovim. Si ya usás Ambar y querés conservar tu Lua, seguí la [guía de actualización y restauración](docs/es/README.md).

Con Arch actualizado y Git instalado, ejecutá estos comandos desde tu usuario habitual.

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
```

El paso con `--deps-only` instala los [paquetes](packages.txt) que falten. `--check` muestra qué archivos cambiarían. Si la comprobación termina bien y estás de acuerdo con la lista, ejecutá lo siguiente.

```bash
bash install.sh --files-only
```

Anotá la ruta del respaldo, cerrá sesión y elegí Hyprland. El [tema de SDDM con las flores](docs/es/sddm.md) se instala aparte. Para bloquear una sesión abierta usá **Super + X**.

[Historial](CHANGELOG.md) · [Cómo contribuir](CONTRIBUTING.md) · [Créditos](CREDITS.md)
