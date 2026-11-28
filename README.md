# hypr-streaming-hub

Netflix, Disney+ and Prime Video on Hyprland, without the annoyances.

[Español](README.es.md)

- **One window, three tabs.** All apps open as tabs of one Hyprland group on the monitor you choose. Open it with one key.
- **Fullscreen that stays.** Disney+ and Prime Video drop out of fullscreen whenever the next episode starts. Once *you* go fullscreen, it stays fullscreen until *you* leave it.
- **Separate audio streams.** Each service shows up with its own name in pavucontrol and the volume mixer, instead of three "Google Chrome" entries.
- **DRM works.** Every tab is a real Google Chrome app window, so Widevine playback works like it does in the browser.

> Status: beta. Tested on Hyprland 0.57.2 with Google Chrome on Arch Linux (HyDE).

## Requirements

- Hyprland **0.57 or newer** with a **Lua** config (`hyprland.lua`). The legacy `hyprland.conf` format is not supported.
- **Google Chrome**, which ships Widevine. Plain Chromium usually cannot play these services.
- PipeWire with `pipewire-pulse`. Only needed for the per-app audio names.

## Install

```sh
git clone https://github.com/<you>/hypr-streaming-hub
cd hypr-streaming-hub
./install.sh
```

The installer does four things:

- copies the Lua modules to `~/.config/hypr/streaming/`;
- creates `config.lua` there, only if it does not exist yet;
- installs `chrome-app` and `add-app` into `~/.local/bin`;
- creates menu entries and audio-name rules for the three default apps.

It never edits your Hyprland config and never reloads anything.

Then add the lines from [`examples/hyprland.lua`](examples/hyprland.lua) to your config and run `hyprctl reload`:

```lua
local streaming_fs = require("streaming.fullscreen")
local hub = require("streaming.hub")

hl.bind("SUPER + ALT + S", function() hub.open() end, { description = "Streaming hub" })
hl.bind("SUPER + F", function() streaming_fs.toggle() end, { description = "Fullscreen" })
```

Replace **every** fullscreen bind you have with `streaming_fs.toggle()`. Leaving fullscreen through a plain dispatcher bind looks exactly like "the site dropped fullscreen", so the window would be put back.

## Usage

| Action | How |
|---|---|
| Open / focus the hub | `SUPER+ALT+S`, or the *Streaming hub* menu entry (`examples/streaming-hub.desktop`) |
| Switch service | Click the tab bar, or use your group binds (`SUPER+CTRL+←/→` in the example) |
| Fullscreen | The player's fullscreen button, or `SUPER+F` |
| Leave fullscreen | `SUPER+F` (or `Esc` while the player itself is fullscreen) |

The hub only groups windows after you opened it. If you open Netflix alone from its menu entry, it behaves as a normal window.

## Configuration

Edit `~/.config/hypr/streaming/config.lua`:

```lua
monitor = "DP-2",  -- where the hub opens (`hyprctl monitors`); nil = focused monitor
apps = {
    { slug = "netflix", name = "Netflix", url = "https://www.netflix.com/" },
    -- ...
},
```

To add another service, run `add-app "Max" https://play.max.com/ max` and add the line it prints to `apps`. The tab order follows the `apps` list for apps the hub launches.

## How it works

- **`bin/chrome-app`** starts each service as a Chrome `--app` window with its **own `--user-data-dir`**.
  - Chrome app windows of a single profile share one audio process, and that process always reports itself as "Google Chrome".
  - A separate instance gets its own audio process. Its `PULSE_PROP` `application.id` survives into PipeWire, where `50-chrome-apps.conf` renames the stream.
  - Each service therefore keeps its own login. You sign in once per app.
- **`fullscreen.lua`** listens to Hyprland's `window.fullscreen` event.
  - Entering fullscreen pins the window.
  - If a pinned window leaves fullscreen and the exit was not requested with `toggle()` or `Esc`, the window is made fullscreen again after 150 ms.
  - Inside a group, fullscreen moves to the new tab when you switch tabs. That case is detected and left alone, so tabs do not fight over fullscreen and the screen does not flicker.
- **`hub.lua`** launches the missing apps, moves them to one workspace on the chosen monitor and adds them to a single group (`HL.Group:add`).

## Known limitations

- **The player's own "exit fullscreen" button does not exit.** It is indistinguishable from the automatic exit on a new episode, so the window is put back. Use `SUPER+F`.
- **Tab titles** are the page titles, so some are long. The look of the tab bar comes from your theme's `group.groupbar` settings.
- **Resolution.** Linux only gets Widevine L3, so services stream at about 720p, the same as in the regular browser.
- **Black video.** `chrome-app` passes `--disable-gpu` by default, because DRM video rendered black with hardware acceleration on the author's machine. If your setup works with acceleration, set `CHROME_APP_FLAGS=""`.
- **Silent Chrome after restarting `pipewire-pulse`.** Chrome loses its audio connection and does not reconnect. Restart the app, or kill its `--utility-sub-type=audio.mojom.AudioService` process, which Chrome relaunches.

## Uninstall

```sh
rm -r ~/.config/hypr/streaming ~/.local/bin/chrome-app ~/.local/bin/add-app
rm ~/.local/share/applications/chrome-app-{netflix,disney,primevideo}.desktop
rm ~/.config/pipewire/pipewire-pulse.conf.d/50-chrome-apps.conf   # if you have no other rules in it
```

Then remove the lines you added to your Hyprland config. App profiles (logins) live in `~/.local/share/chrome-apps/`.

## Disclaimer

This project is not affiliated with or endorsed by Netflix, Disney or Amazon. It only arranges the official websites in windows. It does not bypass DRM or download content.

## License

MIT
