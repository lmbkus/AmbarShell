[ambar](../../README.md) / [Manual](README.md) · [English](../apps.md)

# Aplicaciones y terminal

## Kitty y Bash

Abrí Kitty con **Super + Enter** o Foot con **Super + Ctrl + Enter**. Kitty usa JetBrainsMono Nerd Font de 11 pt, margen de 14 px, fondo al 90 % y pestañas abajo a partir de la segunda. **Ctrl + Shift + C** copia y **Ctrl + Shift + V** pega.

[El prompt](../../ambar/prompt.bash) se carga en Bash interactivo para cuentas comunes fuera de la consola de Linux y de las terminales básicas. Muestra usuario, equipo, ruta, rama o revisión y el último error. Probá cada comando en una terminal nueva.

```bash
type ambar ambar-menu
ambar
ambar-menu
```

`ambar` muestra un resumen si el nombre estaba disponible. En `ambar-menu` usá las flechas o **j/k** y **Enter**. Un número ejecuta la fila directamente.

| Tecla | Acción | Tecla | Acción |
| --- | --- | --- | --- |
| 1 | Sistema | 6 | Música |
| 2 | Notificaciones | 7 | Silencio de avisos |
| 3 | Fondos | 8 | Atajos |
| 4 | Dolphin | 9 | Bloquear |
| 5 | Proyectos | Q o Esc | Salir del menú |
| S | Ajustes | C | Portapapeles |
| W | Wi-Fi | R | Grabar o detener video |
| V | Iniciar o guardar voz | N | Abrir notas de voz |

En Bash, **Ctrl + izquierda** agrega o quita `sudo` de la línea sin ejecutarla. Revisala antes de pulsar Enter. **Alt + B** retrocede una palabra en modo Emacs. Para probar el menú directamente usá `bash "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/menu.bash"`.

## Fastfetch

Ejecutá `fastfetch` o `ambar` en una terminal nueva. La ciudad, etiquetas, separadores y siete puntos usan la paleta guardada. Para RGB hexadecimal usá Fastfetch 2.42 o posterior. El resumen omite la GPU y se muestra a pedido. Se respetan los alias y funciones que ya tengas. Con argumentos, `fastfetch` usa el comando original. En otra shell usá el archivo generado.

```bash
fastfetch --config "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/active/fastfetch.jsonc"
```

## Proyectos y notas

Creá una carpeta por proyecto en `~/Projects`. Se buscan subdirectorios visibles de primer nivel ahí y en `~/projects` y `~/proyectos` si existen. **Super + F4** abre Kitty en el proyecto. **Super + F5** abre Neovim y Kitty juntos. **Super + E** abre el editor.

**Super + F2** muestra `~/notes.md` y **Super + F3** abre btop en espacios flotantes. Desde el menú de acciones se abren como ventanas normales. **Super + Alt + T** inicia un temporizador de 5, 15, 25 o 50 minutos. Quiet puede ocultar sus avisos.

## Neovim y Vim

Si ya usás tu propia configuración, probá [la incluida](../../ambar/init.lua) en la sesión instalada con este comando.

```bash
nvim -u "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/init.lua"
```

Con un búfer vacío y una terminal de al menos 54 columnas por 20 líneas, **n** crea un archivo, **e** explora, **o** abre una ruta, **r** muestra recientes y **q** sale. En modo normal, pulsá **Espacio** y después **w** para guardar, **e** para explorar, **o** para escribir una ruta, **b** para elegir un búfer, **h** para quitar el resaltado o **t** para abrir una terminal inferior. Dos pulsaciones de **Esc** salen del modo terminal. Vim carga [los colores](../../ambar/sunset.vim) y conserva sus propios atajos.

## Lanzador y Dolphin

**Super + D** abre aplicaciones con iconos Papirus Dark, **Super + R** ejecuta comandos y **Super + A** muestra acciones. **Alt + Tab** permite filtrar ventanas en espacios numerados. **Super + B** abre Firefox.

### Verificar Dolphin de tres maneras

Guardá una paleta. Esperá a que terminen las transferencias y cerrá Dolphin antes de cada intento.

1. Abrí el gestor con **Super + O** o **Ambar Files**.
2. Pulsá **Super + D**, buscá **Dolphin** y elegí la entrada habitual.
3. Abrí una ventana nueva de Kitty y ejecutá `dolphin "$HOME/Pictures"`. En Bash, `type dolphin` identifica la función si no había una definición personal.

Si los colores difieren, buscá `X-Ambar-Managed=true` en `~/.local/share/applications/org.kde.dolphin.desktop` y revisá `~/.config/kdeglobals`. Las entradas personales tienen prioridad. En una sesión nueva, Hyprland aporta `QT_QPA_PLATFORMTHEME=kde`, el esquema generado y las rutas XDG para aperturas directas y por D-Bus. Otras aplicaciones Qt pueden heredar Breeze y la misma paleta. Un proceso abierto puede conservar el tema anterior.

## Wi-Fi

Pulsá **Super + I** o hacé clic en la dirección local. Primero aparece la conexión actual y luego las redes por intensidad. **Refresh networks** vuelve a buscar. Elegí la red, confirmá si es abierta o ingresá la contraseña cuando se solicite. **Esc** cancela. Seleccioná la conexión actual y **Disconnect** para desconectarte. La dirección puede demorar unos segundos en aparecer.

[El selector](../../ambar/connections.py) usa NetworkManager activo mediante `nmcli` o iwd autónomo por D-Bus. Para redes ocultas o empresariales configurá el perfil desde el gestor. Comprobá los servicios con `systemctl is-active NetworkManager iwd`. Un solo servicio puede ser suficiente.

## Audio y brillo

**Super + Shift + X** abre el mezclador. Overview controla la salida predeterminada y el brillo. Las teclas multimedia ajustan en pasos de cinco puntos. Player sigue al reproductor MPRIS que está sonando o al primero disponible.

[Atajos](shortcuts.md) · [Comandos](commands.md) · [Soluciones](troubleshooting.md)
