[ambar](../../README.md) / [Manual](README.md) · [English](../testing.md)

# Pruebas

Usá una cuenta de prueba para instalar el escritorio. Los [comandos de desarrollo](../../CONTRIBUTING.es.md#ejecutar-las-pruebas) corren desde la raíz del proyecto. Revisá por separado [los resultados de esta edición](releases/1.0.0-checks.md).

## Ensayo de instalación

Con las herramientas del escritorio disponibles, ejecutá `python3 tests/simulate.py`. El [ensayo](install.md#ensayo-opcional) trabaja en un directorio temporal. Para inspeccionar las rutas reales de tu usuario sin instalar, usá `bash install.sh --check`.

## Cobertura automática

| Pruebas | Qué verifican |
| --- | --- |
| [Primera edición](../../tests/test_ambar.py) y [funciones](../../tests/test_features.py) | Fondos, iconos, colores, entradas, audio sintético, limpieza de avisos y recuperación |
| [Distribución](../../tests/layout.lua) | API simulada de Hyprland, Master, ventanas flotantes, estados y excepciones |
| [Interfaz](../../tests/test_motion.py) | QML fuera de pantalla, animaciones, borradores, grabadoras, acceso, bandeja y anchos entre 1024 y 1920 |
| [Escritorio](../../tests/test_desktop.py) y [configuración](../../tests/test_dotfiles.py) | Avisos, portapapeles, Wi-Fi, batería, escritura del tema y privacidad |
| [Reposo](../../tests/test_idle.py) y [actualización](../../tests/test_refresh.py) | Eventos repetidos, refrescos condicionales, galería y espacios |
| [Comandos](../../tests/test_commands.py) e [instalación](../../tests/test_install.py) | Sintaxis Bash en Markdown, paquetes simulados, colisiones y recuperación |
| [Red](../../tests/test_network.py) | Rutas, enlaces, DHCP y cambios de dirección |
| [Preferencias](../../tests/test_preferences.py) | Validación, persistencia, generación y recuperación |
| [Grabación](../../tests/test_recorder.py) | Selección de región, audio, cancelación, parada y fallos |
| [Manual](../../tests/test_docs.py) | Enlaces, versión, opciones, paletas, acciones, atajos y paquetes |

## Pruebas en el escritorio

| Acción | Resultado esperado |
| --- | --- |
| Iniciar sesión y ejecutar `hyprctl configerrors` | Una barra, un fondo y configuración sin errores |
| Abrir cuatro Kitty en Master, recuperar una ventana dos veces con **Super + Ctrl + T** | Una ventana a la izquierda y tres a la derecha |
| Mostrar y ocultar **Super + Z**, **Super + F2** y **Super + F3** | Cada herramienta conserva su propio espacio |
| Cambiar distribución y separación, salir y volver al espacio | La etiqueta y el diseño corresponden al espacio activo |
| Abrir el notch, invertir la animación y recorrer pestañas | El mosaico se mantiene y el área inferior vuelve a recibir clics al cerrar |
| Cambiar acento, bordes y página inicial, cancelar y después guardar | Solo persiste lo guardado. El borde cambia al mover el foco |
| Alternar fondos incluidos y personales, abrir Kitty y Dolphin desde el atajo, Bash y Rofi | Última imagen elegida y colores consistentes |
| Enviar `notify-send "ambar" "Prueba"`, descartar, recuperar y filtrar | La bandeja distingue activos y recientes. Quiet silencia el aviso |
| Pulsar Clear all, esperar cuatro segundos y repetir confirmando | El primer intento vence. El segundo vacía ambas listas |
| Activar el historial, copiar texto de ejemplo, recuperar y borrar el historial | El selector pide consentimiento al volver |
| Grabar voz con **Super + Alt + V** dos veces y reproducir | Indicador, confirmación y archivo audible |
| Grabar región silenciosa, pantalla con audio y cancelar otra región | Dos videos reproducibles y ninguna captura activa al cancelar |
| Probar brillo, salida, teclas multimedia, conexión y **Super + U** | Responden los dispositivos disponibles y cambia la visibilidad de la IP |
| Elegir Log out, pulsar Enter una vez y Esc dos veces | Se cancela la confirmación y queda abierta la sesión |
| Verificar teclado, bloquear, desbloquear y probar inactividad | Se recupera la sesión y la pantalla despierta al recibir entrada |
| [Probar SDDM](sddm.md) con texto ficticio | Flores, usuario, selector de sesión y campo de contraseña |
| Salir y [restaurar](install.md#restaurar) | Se recuperan los archivos previos y permanecen medios y paquetes |

## Revisar la publicación

Después de preparar solo los archivos deseados, comprobá también los recursos binarios.

```bash
git diff --cached --check
git diff --cached --stat
git status --short
git ls-files --stage install.sh
```

Verificá que `install.sh` sea ejecutable, la portada aparezca en la raíz y las dos guías abran la demo. Probá el archivo comprimido en una carpeta limpia.
