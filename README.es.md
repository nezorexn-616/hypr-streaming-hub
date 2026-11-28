# hypr-streaming-hub

Netflix, Disney+ y Prime Video en Hyprland, sin las molestias de siempre.

[English](README.md)

- **Una ventana, tres pestañas.** Las tres apps se abren como pestañas de un grupo de Hyprland en el monitor que elijas. Se abren con una tecla.
- **Pantalla completa que no se pierde.** Disney+ y Prime Video se salen de pantalla completa cada vez que empieza el siguiente capítulo. Cuando *tú* pones pantalla completa, se queda así hasta que *tú* la quitas.
- **Audio por separado.** Cada servicio sale con su nombre en pavucontrol y en el mezclador, en vez de tres entradas "Google Chrome".
- **El DRM funciona.** Cada pestaña es una ventana de app de Google Chrome de verdad, así que el vídeo con Widevine va igual que en el navegador.

> Estado: beta. Probado en Hyprland 0.57.2 con Google Chrome en Arch Linux (HyDE).

## Requisitos

- Hyprland **0.57 o posterior** con config en **Lua** (`hyprland.lua`). El formato antiguo `hyprland.conf` no está soportado.
- **Google Chrome**, que trae Widevine. Chromium normal no suele poder reproducir estos servicios.
- PipeWire con `pipewire-pulse`. Solo hace falta para los nombres de audio por app.

## Instalación

```sh
git clone https://github.com/<tu-usuario>/hypr-streaming-hub
cd hypr-streaming-hub
./install.sh
```

El instalador hace cuatro cosas:

- copia los módulos Lua a `~/.config/hypr/streaming/`;
- crea ahí `config.lua`, solo si no existe ya;
- instala `chrome-app` y `add-app` en `~/.local/bin`;
- crea las entradas de menú y las reglas de nombre de audio para las tres apps por defecto.

No toca tu config de Hyprland ni recarga nada.

Después copia en tu config las líneas de [`examples/hyprland.lua`](examples/hyprland.lua) y ejecuta `hyprctl reload`.

Cambia **todos** tus binds de pantalla completa por `streaming_fs.toggle()`. Si sales de pantalla completa con un bind normal, para el módulo es igual que si la web se hubiera salido sola, y la volvería a poner.

## Uso

| Acción | Cómo |
|---|---|
| Abrir o enfocar el hub | `SUPER+ALT+S`, o la entrada de menú *Streaming hub* |
| Cambiar de servicio | Clic en la barra de pestañas, o tus binds de grupo (`SUPER+CTRL+←/→` en el ejemplo) |
| Pantalla completa | El botón del reproductor, o `SUPER+F` |
| Salir de pantalla completa | `SUPER+F` (o `Esc` si es el reproductor el que está en pantalla completa) |

El hub solo agrupa ventanas después de que lo hayas abierto. Si abres Netflix sola desde su entrada de menú, se comporta como una ventana normal.

## Configuración

Edita `~/.config/hypr/streaming/config.lua`. Ahí eliges el monitor (`monitor = "DP-2"`, o `nil` para usar el que tenga el foco) y la lista de apps.

Para añadir otro servicio, ejecuta `add-app "Max" https://play.max.com/ max` y copia en `apps` la línea que te muestra.

## Limitaciones conocidas

- **El botón "salir de pantalla completa" del reproductor no saca.** Es indistinguible de la salida automática al cambiar de capítulo, así que la ventana vuelve a ponerse. Usa `SUPER+F`.
- **Títulos de las pestañas.** Son los títulos de cada web, y algunos salen largos.
- **Resolución.** En Linux solo hay Widevine L3, así que los servicios van a unos 720p, igual que en el navegador normal.
- **Vídeo en negro.** `chrome-app` usa `--disable-gpu` por defecto, porque en el equipo del autor el vídeo con DRM salía en negro con aceleración por hardware. Si a ti te funciona con aceleración, pon `CHROME_APP_FLAGS=""`.

## Aviso

Este proyecto no está afiliado a Netflix, Disney ni Amazon, ni cuenta con su respaldo. Solo coloca en ventanas las webs oficiales. No salta el DRM ni descarga contenido.

## Licencia

MIT
