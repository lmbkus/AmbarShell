# Ambar

[English](README.en.md) · [Instalación y uso](docs/es/README.md) · [SDDM](docs/es/sddm.md)

Mi escritorio para Arch Linux con Hyprland y Quickshell. Uso Grid para repartir las ventanas. Con tres queda una grande a la izquierda y dos a la derecha. Al abrir la cuarta se arma una cuadrícula de 2 × 2.

![Escritorio con el calendario abierto](media/overview.jpg)

Desde el reloj manejo la música, el calendario y el volumen. Al pausar la música desaparecen las barras de CAVA. Para cambiar el fondo uso **Super + P** y dejo que la paleta siga los colores de la imagen.

## Los laterales

A la izquierda tengo un bloc para copiar algo rápido y una superficie para dibujar. A la derecha puedo revisar procesos y aplicaciones de inicio. Los dos paneles toman el color del escritorio.

![Vista del panel de notas en Qt con el fondo del puente](media/notepad.png)

El bloc mantiene el texto al cerrar el panel. Si vas a reiniciar la shell, copialo antes.

## Instalación

En Arch actualizado, desde tu usuario habitual, revisá primero [los paquetes](packages.txt) y [el instalador](install.py).

```bash
git clone https://github.com/lmbkus/AmbarShell.git
cd AmbarShell
bash install.sh --deps-only
bash install.sh --check
bash install.sh --files-only
```

La instalación completa reemplaza la configuración de Hyprland. Si ya tenés Ambar, leé [cómo conservar tu configuración y volver atrás](docs/es/README.md).

## Atajos

| Teclas | Acción |
| --- | --- |
| Super + D | Aplicaciones |
| Super + , | Ajustes |
| Super + Tab | Cambiar distribución |
| Super + Alt + ← | Notepad y Paint |
| Super + Alt + → | Activity |
| Super + Y | Reproductor |
| Super + F7 | Calendario |
| Super + X | Bloquear sesión |

[Todos los atajos](ambar/shortcuts.txt) · [Cambios](CHANGELOG.md) · [Créditos](CREDITS.md)
