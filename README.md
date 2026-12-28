# AmbarShell

Escritorio para **Hyprland y Quickshell** en Arch Linux. La configuración inicial combina la paleta Ash con *El ángel caído*, un reloj vertical, un calendario y un visualizador de audio.

![Escritorio de AmbarShell con la barra flotante y los tres widgets](docs/diseno/escritorio.jpg)

[Instalación](#instalación-en-arch-linux) · [Capturas](#capturas) · [Atajos](#atajos) · [English](README.en.md)

## Instalación en Arch Linux

Se requiere una cuenta de usuario con acceso a sudo, conexión a Internet y un entorno gráfico compatible con Wayland. Desde una TTY o una sesión distinta de Hyprland, ejecutar como usuario normal.

```bash
sudo pacman -Syu --needed git
git clone --depth 1 https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash Instalar.sh --packages
```

El instalador usa Pacman para instalar las [dependencias](portable/packages.txt), valida Hyprland y Quickshell y prepara los archivos de la sesión. Si encuentra una configuración de Hyprland, solicita confirmación y guarda un respaldo antes de reemplazarla.

Al finalizar, seleccionar **Hyprland** en el gestor de inicio de sesión o ejecutar `start-hyprland` desde una TTY.

[Archivos instalados, configuración y restauración](portable/INSTALAR.md) · [Tema opcional de SDDM](portable/INSTALAR.md#sddm)

## Capturas

Sesión a 1600 × 900 con un perfil de prueba. El notch reúne el reproductor, la agenda, el clima y las métricas del equipo. Al reproducir audio, las barras de CAVA responden a la salida activa.

| Notch | Ajustes |
| :-- | :-- |
| ![Notch con calendario, reproductor y controles](docs/diseno/notch.jpg) | ![Ajustes de fondo y color](docs/diseno/ajustes.jpg) |
| **Lanzador** | **Galería de fondos** |
| ![Búsqueda de aplicaciones en el notch](docs/diseno/lanzador.jpg) | ![Galería de fondos estáticos y animados](docs/diseno/fondos.jpg) |
| **Notas y dibujo** | **Notificaciones** |
| ![Bloc de notas y dibujo en el panel izquierdo](docs/diseno/lateral.jpg) | ![Centro de notificaciones y acciones rápidas](docs/diseno/notificaciones.jpg) |

## Atajos

| Teclas | Acción |
| --- | --- |
| `Super + Enter` | Abrir Kitty |
| `Super + R` | Buscar aplicaciones |
| `Super + ,` | Abrir ajustes |
| `Super + Shift + A` | Expandir el notch |
| `Super + Shift + N` | Abrir notificaciones |
| `Super + Alt + ←` | Abrir notas y dibujo |
| `Super + Alt + →` | Ver actividad y servicios |
| `Super + P` | Elegir fondo |
| `Super + Tab` | Cambiar la distribución de ventanas |
| `Alt + Tab` | Cambiar de ventana |
| `Super + F1` | Mostrar todos los atajos |

[Lista completa de atajos](fuentes/ambar/shortcuts.txt) · [Personalización](DISENO.md) · [Pruebas](docs/AUDITORIA.md) · [Créditos](CREDITS.md)
