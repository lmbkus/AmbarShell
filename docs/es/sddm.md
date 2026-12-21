[ambar](../../README.md) / [Manual](README.md) · [English](../sddm.md)

# Acceso con SDDM

![Acceso con el fondo Dahlias, el reloj y el campo Password](../../media/login.jpg)

SDDM aparece antes de iniciar sesión. Dentro de Hyprland, **Super + X** [bloquea tu sesión](README.md). Podés seguir usando tu método de acceso habitual. El instalador del escritorio deja la configuración del sistema intacta.

## Verificar la sesión

Desde la raíz del proyecto, con una consola de respaldo disponible, revisá el gestor de acceso y la lista de sesiones.

```bash
pwd
ls sddm/ambar
systemctl status display-manager.service --no-pager
ls /usr/share/wayland-sessions/
```

Si usás consola, es normal que falte la unidad del gestor gráfico. Verificá que exista una entrada de Hyprland. Si hay otro gestor activo, mantenelo mientras probás el tema.

## Probar sin activar

En Arch al día, instalá los componentes que falten. Ejecutá la segunda línea desde una sesión gráfica con tu usuario habitual.

```bash
sudo pacman -S --needed sddm qt6-imageformats inter-font
sddm-greeter-qt6 --test-mode --theme "$PWD/sddm/ambar"
```

Buscá las flores rojas, el reloj, el selector de usuario y el campo oscuro **Password**. El selector de sesión aparece abajo a la izquierda. Escribí datos ficticios y cerrá con **Alt + F4**. La vista previa permite probar la interfaz. La autenticación real requiere SDDM en funcionamiento. Si falta la imagen, la pantalla queda vacía o hay errores QML, corregilos antes de avanzar.

## Instalar el tema

El bloque se detiene si alguno de los destinos ya existe. Revisá cualquier copia previa. SDDM usa su propio archivo de imagen, disponible antes de montar tu carpeta personal.

```bash
(
  set -eu
  theme=/usr/share/sddm/themes/ambar
  config=/etc/sddm.conf.d/90-ambar.conf
  if sudo test -e "$theme" || sudo test -L "$theme" || sudo test -e "$config" || sudo test -L "$config"; then
    echo "Ya existe el tema o su archivo de selección."
    exit 1
  fi
  sudo install -d -m 755 "$theme" /etc/sddm.conf.d
  sudo install -m 644 sddm/ambar/{Main.qml,metadata.desktop,flowers.webp} "$theme/"
  printf '[Theme]\nCurrent=ambar\n' | sudo tee "$config" >/dev/null
)
```

Revisá si otro archivo posterior o `/etc/sddm.conf` redefine `Current=`. Probá la copia instalada.

```bash
grep -HsE '^\[Theme\]|^Current=' /etc/sddm.conf.d/*.conf /etc/sddm.conf
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/ambar
```

## Activar en el próximo arranque

Si ya usás SDDM, guardá tu trabajo y reiniciá el equipo cuando quieras. Si entrás por consola y querés pasar al acceso gráfico, confirmá primero que ningún otro gestor controla el servicio. En ese caso, habilitá SDDM una sola vez.

```bash
sudo systemctl enable sddm.service
```

Reiniciar el gestor desde el escritorio cerraría la sesión actual. En el próximo inicio, elegí o escribí tu usuario, elegí **Hyprland** e ingresá la contraseña. Un rechazo vacía el campo. Reiniciar y apagar piden confirmación.

## Volver al tema anterior

Si falla la pantalla de acceso, entrá por **Ctrl + Alt + F3**. Desactivá únicamente el archivo de selección creado en esta guía y revisá el registro local.

```bash
sudo mv -n /etc/sddm.conf.d/90-ambar.conf /etc/sddm.conf.d/90-ambar.conf.disabled
journalctl -b -u sddm.service --no-pager -n 50
```

Si habilitaste SDDM en el paso anterior y querés volver a la consola, ejecutá `sudo systemctl disable sddm.service`. Reiniciá después de guardar tu trabajo. La carpeta del tema inactivo puede quedar instalada. [Volver a la instalación](README.md)
