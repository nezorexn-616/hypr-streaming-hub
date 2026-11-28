# hypr-streaming-hub

Netflix, Disney+ y Prime Video en Hyprland, sin las molestias de siempre.

[English](README.md)

- **Una ventana, tres pestañas.** Las tres apps se abren como pestañas de un grupo de Hyprland en el monitor que elijas. Se abren con una tecla.
- **Pantalla completa que no se pierde.** Disney+ y Prime Video se salen de pantalla completa cada vez que empieza el siguiente capítulo. Cuando *tú* pones pantalla completa, se queda así hasta que *tú* la quitas, también con el botón del propio reproductor.
- **Audio por separado.** Cada servicio sale con su nombre en pavucontrol y en el mezclador, en vez de tres entradas "Google Chrome".
- **El DRM funciona.** Cada pestaña es una ventana de app de Google Chrome de verdad, así que el vídeo con Widevine va igual que en el navegador.
- **Se comporta como una sola app.** Al cambiar de pestaña se pausa la que dejas, las demás ventanas no se cuelan en el hub, y un solo bind de cerrar (o la ✕ opcional de la barra de pestañas) cierra el hub entero.

> Probado en Hyprland 0.57.2 con Google Chrome en Arch Linux (HyDE).

## Requisitos

- Hyprland **0.57 o posterior** con config en **Lua** (`hyprland.lua`). El formato antiguo `hyprland.conf` no está soportado.
- **Google Chrome**, que trae Widevine. Chromium normal no suele poder reproducir estos servicios.
- **playerctl**, para pausar al cambiar de pestaña y para detectar el cambio de capítulo.
- PipeWire con `pipewire-pulse`. Solo hace falta para los nombres de audio por app.
- Opcional, para el botón ✕ de cerrar: `python-gobject`, GTK 3 y `gtk-layer-shell`.

En Arch: `sudo pacman -S playerctl` (más `python-gobject gtk3 gtk-layer-shell` para el botón) y `google-chrome` desde AUR.

## Instalación

```sh
git clone https://github.com/nezorexn-616/hypr-streaming-hub
cd hypr-streaming-hub
./install.sh                  # o bien: ./install.sh --close-button
```

El instalador:

- copia los módulos Lua a `~/.config/hypr/streaming/`;
- crea ahí `config.lua`, solo si no existe ya;
- instala los scripts auxiliares en `~/.local/bin`;
- crea las entradas de menú y las reglas de nombre de audio para las tres apps por defecto;
- activa el servicio de usuario `streaming-meta-watch`, y también `streaming-hub-close` si usas `--close-button`.

No toca tu config de Hyprland ni la recarga.

Después copia en tu config las líneas de [`examples/hyprland.lua`](examples/hyprland.lua) y ejecuta `hyprctl reload`.

Cambia **todos** tus binds de pantalla completa por `streaming_fs.toggle()`. Si sales de pantalla completa con un bind normal sin tocar el ratón, para el módulo es igual que si la web se hubiera salido sola, y la volvería a poner.

## Uso

| Acción | Cómo |
|---|---|
| Abrir o enfocar el hub | `SUPER+ALT+S`, o la entrada de menú *Streaming hub* (`examples/streaming-hub.desktop`) |
| Cambiar de servicio | Clic en la barra de pestañas, o tus binds de grupo (`SUPER+CTRL+←/→` en el ejemplo). La pestaña que dejas se pausa. |
| Pantalla completa | El botón del reproductor, o `SUPER+F` |
| Salir de pantalla completa | El botón del reproductor, `Esc` o `SUPER+F` |
| Cerrar el hub | La ✕ de la barra de pestañas (`--close-button`), o un bind de cerrar que llame a `hub.close()` |

El hub solo agrupa ventanas después de que lo hayas abierto. Si abres Netflix sola desde su entrada de menú, se comporta como una ventana normal.

### Funciones Lua

| Función | Qué hace |
|---|---|
| `hub.open()` | Abre las apps que falten y las junta como pestañas en el monitor del hub |
| `hub.app(slug)` | Enfoca esa app (su pestaña), o la abre si no está abierta |
| `hub.close()` | Para tu bind de cerrar: en una pestaña del hub cierra el hub entero; fuera, la ventana activa |
| `hub.close_hub()` | Cierra todas las ventanas del hub, esté donde esté el foco |
| `streaming_fs.toggle()` | Alterna la pantalla completa y, al quitarla, la quita de verdad |

## Configuración

Edita `~/.config/hypr/streaming/config.lua`. Cada opción viene explicada en el propio fichero, y los cambios se aplican con `hyprctl reload`:

```lua
monitor = "DP-2",  -- dónde se abre el hub (`hyprctl monitors`); nil = el monitor con el foco
apps = {
    { slug = "netflix", name = "Netflix", url = "https://www.netflix.com/" },
    -- ...
},
```

| Opción | Por defecto | Qué hace |
|---|---|---|
| `monitor` | `nil` | Monitor donde se abre el hub |
| `apps` | Netflix, Disney+, Prime Video | Apps del hub, en el orden de las pestañas |
| `sticky_fullscreen` | `true` | Vuelve a poner la pantalla completa si la web la quita sola |
| `detect_player_exit` | `true` | Deja que funcione el botón de salir del propio reproductor |
| `activity_ms` | `3000` | Cuánto tiempo cuenta como «estabas usando el ratón o el teclado» |
| `guard` | `~/.local/bin/streaming-fs-guard` | Detector de «siguiente capítulo»; `nil` para desactivarlo |
| `pause_on_tab_switch` | `true` | Pausa la pestaña que dejas al cambiar de pestaña |
| `keep_others_out` | `true` | Saca del hub las ventanas ajenas que se cuelan en el grupo |

Para añadir otro servicio, ejecuta `add-app "Max" https://play.max.com/ max` y copia en `apps` la línea que te muestra. Crea su entrada de menú y su regla de nombre de audio. Después reinicia `pipewire-pulse` (lee antes la limitación sobre Chrome sin sonido).

## Cómo funciona

- **`bin/chrome-app`** abre cada servicio como ventana `--app` de Chrome con su **propio `--user-data-dir`**.
  - Las ventanas de app de un mismo perfil comparten un único proceso de audio, y ese proceso siempre se presenta como "Google Chrome".
  - Una instancia aparte tiene su propio proceso de audio. Su `application.id` (puesto con `PULSE_PROP`) llega hasta PipeWire, donde `50-chrome-apps.conf` le cambia el nombre.
  - Por eso cada servicio guarda su propia sesión: hay que iniciar sesión una vez en cada app.
- **`fullscreen.lua`** escucha el evento `window.fullscreen` de Hyprland.
  - Al entrar en pantalla completa, la ventana queda «fijada».
  - Si una ventana fijada sale de pantalla completa sin que hayas hecho nada (ni `toggle()`, ni `Esc`, ni ratón o teclado en los últimos 3 s), se vuelve a poner a los 150 ms.
  - Si hubo actividad, la salida cuenta como tuya, porque así es como se ve pulsar el botón del reproductor. La excepción es la miniatura de «siguiente capítulo»: si el vídeo cambia en los segundos de alrededor de la salida, `streaming-fs-guard` vuelve a poner la pantalla completa. Para saberlo usa `streaming-meta-watch`, que sigue los metadatos MPRIS con playerctl.
  - Dentro de un grupo, al cambiar de pestaña la pantalla completa pasa a la nueva. Ese caso se detecta y se deja en paz, para que las pestañas no se peleen por la pantalla completa y la pantalla no parpadee.
- **`hub.lua`** abre las apps que falten, las lleva a un mismo escritorio del monitor elegido y las junta en un grupo, en el orden de la config.
  - Pulsar la tecla otra vez mientras Chrome arranca no abre una copia.
  - Si una app aún se está cerrando, espera a que termine antes de volver a abrirla; si no, Chrome descarta la petición sin decir nada.
  - Las ventanas que `group.auto_group` mete en el hub se vuelven a sacar.
- **`bin/streaming-hub-close`** (opcional) es una superficie layer-shell diminuta colocada sobre el extremo derecho de la barra de pestañas, porque esa barra no admite botones. Solo se ve cuando el hub está en el escritorio visible y no está a pantalla completa.

## Limitaciones conocidas

- **Títulos de las pestañas.** Son los títulos de cada web, y algunos salen largos.
- **Resolución.** En Linux solo hay Widevine L3, así que los servicios van a unos 720p, igual que en el navegador normal.
- **Vídeo en negro.** `chrome-app` usa `--disable-gpu` por defecto, porque en el equipo del autor el vídeo con DRM salía en negro con aceleración por hardware. Si a ti te funciona con aceleración, pon `CHROME_APP_FLAGS=""`.
- **Chrome sin sonido tras reiniciar `pipewire-pulse`.** Chrome pierde la conexión de audio y no la recupera. Reinicia la app, o mata su proceso `--utility-sub-type=audio.mojom.AudioService` (Chrome lo vuelve a lanzar).
- **El clic central cierra la pestaña.** Es lo que hace Hyprland por defecto. Si te molesta, pon `group.groupbar.middle_click_close = false`.

## Desinstalar

```sh
./uninstall.sh            # conserva config.lua, las sesiones de las apps y las reglas de audio
./uninstall.sh --purge    # borra también eso
```

Después quita las líneas que añadiste a tu config de Hyprland.

## Aviso

Este proyecto no está afiliado a Netflix, Disney ni Amazon, ni cuenta con su respaldo. Solo coloca en ventanas las webs oficiales. No salta el DRM ni descarga contenido.

## Licencia

[MIT](LICENSE)
