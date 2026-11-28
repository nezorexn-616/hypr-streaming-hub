# hypr-streaming-hub

Netflix, Disney+ and Prime Video on Hyprland, without the annoyances.

[Español](README.es.md)

- **One window, three tabs.** All apps open as tabs of one Hyprland group on the monitor you choose. Open it with one key.
- **Fullscreen that stays.** Disney+ and Prime Video drop out of fullscreen whenever the next episode starts. Once *you* go fullscreen, it stays fullscreen until *you* leave it, including with the player's own exit button.
- **Separate audio streams.** Each service shows up with its own name in pavucontrol and the volume mixer, instead of three "Google Chrome" entries.
- **DRM works.** Every tab is a real Google Chrome app window, so Widevine playback works like it does in the browser.
- **Behaves like one app.** Switching tabs pauses the one you leave, other windows never end up inside the hub, and one close bind (or the optional ✕ on the tab bar) closes the whole hub.

> Tested on Hyprland 0.57.2 with Google Chrome on Arch Linux (HyDE).

## Requirements

- Hyprland **0.57 or newer** with a **Lua** config (`hyprland.lua`). The legacy `hyprland.conf` format is not supported.
- **Google Chrome**, which ships Widevine. Plain Chromium usually cannot play these services.
- **playerctl**, for pausing on tab switch and for the "next episode" detection.
- PipeWire with `pipewire-pulse`. Only needed for the per-app audio names.
- Optional, for the ✕ close button: `python-gobject`, GTK 3 and `gtk-layer-shell`.

On Arch: `sudo pacman -S playerctl` (plus `python-gobject gtk3 gtk-layer-shell` for the button) and `google-chrome` from the AUR.

## Install

```sh
git clone https://github.com/nezorexn-616/hypr-streaming-hub
cd hypr-streaming-hub
./install.sh                  # or: ./install.sh --close-button
```

The installer:

- copies the Lua modules to `~/.config/hypr/streaming/`;
- creates `config.lua` there, only if it does not exist yet;
- installs the helper scripts into `~/.local/bin`;
- creates menu entries and audio-name rules for the three default apps;
- enables the `streaming-meta-watch` user service, plus `streaming-hub-close` with `--close-button`.

It never edits your Hyprland config and never reloads it.

Then add the lines from [`examples/hyprland.lua`](examples/hyprland.lua) to your config and run `hyprctl reload`:

```lua
local streaming_fs = require("streaming.fullscreen")
local hub = require("streaming.hub")

hl.bind("SUPER + ALT + S", function() hub.open() end, { description = "Streaming hub" })
hl.bind("SUPER + F", function() streaming_fs.toggle() end, { description = "Fullscreen" })
```

Replace **every** fullscreen bind you have with `streaming_fs.toggle()`. If you leave fullscreen with a plain dispatcher bind and do not touch the mouse, it looks exactly like "the site dropped fullscreen", so the window would be put back.

## Usage

| Action | How |
|---|---|
| Open / focus the hub | `SUPER+ALT+S`, or the *Streaming hub* menu entry (`examples/streaming-hub.desktop`) |
| Switch service | Click the tab bar, or use your group binds (`SUPER+CTRL+←/→` in the example). The tab you leave is paused. |
| Fullscreen | The player's fullscreen button, or `SUPER+F` |
| Leave fullscreen | The player's exit button, `Esc`, or `SUPER+F` |
| Close the hub | The ✕ on the tab bar (`--close-button`), or a close bind mapped to `hub.close()` |

The hub only groups windows after you opened it. If you open Netflix alone from its menu entry, it behaves as a normal window.

### Lua API

| Function | What it does |
|---|---|
| `hub.open()` | Launch the missing apps and gather them as tabs on the hub monitor |
| `hub.app(slug)` | Focus that app (its tab), or launch it if it is not open |
| `hub.close()` | For your close bind: on a hub tab it closes the whole hub, elsewhere the active window |
| `hub.close_hub()` | Close every hub window, wherever the focus is |
| `streaming_fs.toggle()` | Fullscreen toggle that leaves fullscreen for real |

## Configuration

Edit `~/.config/hypr/streaming/config.lua`. It is documented inline, and `hyprctl reload` applies it:

```lua
monitor = "DP-2",  -- where the hub opens (`hyprctl monitors`); nil = focused monitor
apps = {
    { slug = "netflix", name = "Netflix", url = "https://www.netflix.com/" },
    -- ...
},
```

| Option | Default | What it does |
|---|---|---|
| `monitor` | `nil` | Monitor where the hub opens |
| `apps` | Netflix, Disney+, Prime Video | Hub apps, in tab order |
| `sticky_fullscreen` | `true` | Put fullscreen back when the site drops it |
| `detect_player_exit` | `true` | Let the player's own exit button work |
| `activity_ms` | `3000` | How recent mouse/keyboard input must be to count as "you were using it" |
| `guard` | `~/.local/bin/streaming-fs-guard` | "Next episode" detector; `nil` disables it |
| `pause_on_tab_switch` | `true` | Pause the tab you leave |
| `keep_others_out` | `true` | Move other windows back out of the hub |

To add another service, run `add-app "Max" https://play.max.com/ max` and add the line it prints to `apps`. Tabs follow the order of the `apps` list.

## How it works

- **`bin/chrome-app`** starts each service as a Chrome `--app` window with its **own `--user-data-dir`**.
  - Chrome app windows of a single profile share one audio process, and that process always reports itself as "Google Chrome".
  - A separate instance gets its own audio process. Its `PULSE_PROP` `application.id` survives into PipeWire, where `50-chrome-apps.conf` renames the stream.
  - Each service therefore keeps its own login. You sign in once per app.
- **`fullscreen.lua`** listens to Hyprland's `window.fullscreen` event.
  - Entering fullscreen pins the window.
  - When a pinned window leaves fullscreen without your input (no `toggle()`, no `Esc`, no mouse or keyboard activity in the last 3 s), it is made fullscreen again after 150 ms.
  - With recent activity, the exit counts as yours, since that is what clicking the player's button looks like. One exception is clicking the "next episode" thumbnail. If the video changes within a few seconds of the exit, `streaming-fs-guard` restores fullscreen. It relies on `streaming-meta-watch`, which follows MPRIS metadata through playerctl.
  - Inside a group, fullscreen moves to the new tab when you switch tabs. That case is detected and left alone, so tabs do not fight over fullscreen and the screen does not flicker.
- **`hub.lua`** launches the missing apps, moves them to one workspace on the chosen monitor and adds them to a single group, in config order.
  - A second key press while Chrome is starting does not open a duplicate.
  - A relaunch waits for a profile that is still shutting down; otherwise Chrome silently drops the request.
  - Windows that `group.auto_group` pushes into the hub are moved back out.

## Known limitations

- **Tab titles** are the page titles, so some are long. The look of the tab bar comes from your theme's `group.groupbar` settings.
- **Resolution.** Linux only gets Widevine L3, so services stream at about 720p, the same as in the regular browser.
- **Black video.** `chrome-app` passes `--disable-gpu` by default, because DRM video rendered black with hardware acceleration on the author's machine. If your setup works with acceleration, set `CHROME_APP_FLAGS=""`.
- **Silent Chrome after restarting `pipewire-pulse`.** Chrome loses its audio connection and does not reconnect. Restart the app, or kill its `--utility-sub-type=audio.mojom.AudioService` process, which Chrome relaunches.
- **Middle click on a tab closes it.** That is Hyprland's default. If it bothers you, set `group.groupbar.middle_click_close = false`.

## Uninstall

```sh
./uninstall.sh            # keeps config.lua, app logins and audio rules
./uninstall.sh --purge    # removes those too
```

Then remove the lines you added to your Hyprland config.

## Disclaimer

This project is not affiliated with or endorsed by Netflix, Disney or Amazon. It only arranges the official websites in windows. It does not bypass DRM or download content.

## License

[MIT](LICENSE)
