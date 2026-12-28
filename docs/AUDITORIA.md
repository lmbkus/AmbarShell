# Pruebas

Los comandos se ejecutan desde la raíz del proyecto como usuario normal. Los perfiles de prueba usan directorios temporales.

| Comando | Cobertura |
| --- | --- |
| `bash scripts/verificar.sh` | Sintaxis, pruebas de Python, atajos y distribuciones de Lua, componentes de Qt Quick y opciones de configuración |
| `bash tests/portable.sh` | Instalación, copias reproducibles, integridad, preservación de archivos y restauración |
| `bash tests/sddm.sh` | Tema de inicio de sesión y controles con usuarios de prueba |
| `bash scripts/auditar.sh` | Conjunto completo, incluidas sesiones virtuales a 1280 × 720, 1600 × 900 y 1920 × 1080 |

Las pruebas completas requieren las [dependencias de la sesión](../portable/packages.txt), KWin con backend virtual, SDDM para Qt 6, Qt Test, qmlformat, qmllint, qmltestrunner, luac, unzip, wtype, python-dbus y python-gobject.

En los escritorios virtuales se comprueban la recarga de QML, las notificaciones, los cambios de ventana y distribución, la reproducción de audio en dos salidas y la grabación de pantalla completa y por región. La instalación de paquetes, la autenticación y los controles de energía se simulan.

## Capturas

```bash
bash tests/wayland.sh --captures docs/diseno
AMBAR_SDDM_PREVIEW="$PWD/docs/diseno/SDDM.png" bash tests/sddm.sh
```

La sesión de captura usa un nombre de usuario de prueba, la dirección de red oculta y una salida de audio virtual. La vista de SDDM usa los componentes del tema en Qt Test.

## Paquetes

```bash
bash scripts/portable.sh
bash Ambar.run --verify
```

El empaquetador genera `Ambar.zip` y `Ambar.run` con el mismo contenido y un manifiesto SHA-256. El modo `--verify` valida los archivos de estas entregas.
