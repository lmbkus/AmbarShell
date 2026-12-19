[ambar](../../README.md) / [Manual](README.md) · [English](../tiling.md)

# Ventanas y espacios

La barra reserva 46 píxeles lógicos. Abrir el notch conserva ese espacio. Hyprland solicita el modo preferido de la pantalla, ubicación automática y escala 1.

## Probar Master

Elegí un espacio numerado vacío y usá **Super + Tab** hasta que la barra indique **Master**. Abrí terminales con **Super + Enter**. Una ocupa toda el área disponible. Con dos, la pantalla se divide por mitades. Al abrir la tercera y la cuarta, la primera mantiene la izquierda y las demás se apilan a la derecha en orden. Las medidas finales dependen de la escala, bordes, separaciones y mínimos de cada aplicación.

| Distribución | Posición | Super + Shift + Enter | Super + N |
| --- | --- | --- | --- |
| Master | Principal a la izquierda y pila a la derecha | Intercambiar con la principal | Volver al 50 % |
| Dwindle | Divisiones sucesivas | Cambiar la dirección del corte | Igualar las partes |
| Monocle | Una ventana visible por vez | Sin acción de distribución | Sin acción de distribución |

## Recuperar una ventana flotante

Enfocá la ventana y pulsá **Super + Ctrl + T**. Vuelve a Master, quita pantalla completa, maximización y fijación e integra esa ventana al mosaico. Repetir el atajo la deja en el mosaico. **Super + T** alterna el estado flotante. La regla `ambar-tiled-terminals` cubre Kitty, Foot y footclient sin diálogos modales.

Los espacios especiales conservan su tamaño centrado del 76 % del ancho y el 67 % del alto. Repetí **Super + Z** para la terminal `ambar-shell`, **Super + F2** para `ambar-notes` o **Super + F3** para `ambar-stats`.

## Organizar un proyecto

**Super + F5** abre Neovim y Kitty en el proyecto. Usá **Super + Espacio** para cambiar el foco y **Super + G** para ajustar la separación. **Super + 1–9** cambia de espacio. Agregá **Shift** para mover la ventana y seguirla o **Alt** para enviarla sin moverte.

**Super + izquierda/derecha** recorre los espacios. Con **Ctrl** salta los vacíos. También podés deslizar tres dedos. **Super + Grave** vuelve al espacio anterior. **Super + M** aparta una ventana y **Super + Shift + M** recupera una en el espacio actual.

## Inspeccionar una ventana

Ejecutá este bloque en Kitty y enfocá la ventana durante los tres segundos de espera.

```bash
sleep 3
hyprctl -j activewindow | python3 -c '
import json, sys
w = json.load(sys.stdin)
for key in ("class", "floating", "pinned", "fullscreen", "at", "size"):
    print(key, w.get(key))
print("workspace", w.get("workspace", {}).get("id"))
'
```

El informe omite el título de la ventana. Revisá `hyprctl configerrors` y compará con [hyprland.lua](../../hyprland.lua). Para informar un problema anotá la escala, el orden de apertura, la distribución y las reglas personales.
