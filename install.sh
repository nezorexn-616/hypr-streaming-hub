#!/bin/sh
# Install hypr-streaming-hub for the current user. Safe to re-run: it never overwrites
# your config.lua, and it does not touch your Hyprland config or reload anything.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
hypr="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/streaming"
bin="$HOME/.local/bin"

mkdir -p "$hypr" "$bin"
cp "$here"/lua/streaming/apps.lua "$here"/lua/streaming/fullscreen.lua "$here"/lua/streaming/hub.lua "$hypr/"
if [ ! -f "$hypr/config.lua" ]; then
	cp "$here/lua/streaming/config.example.lua" "$hypr/config.lua"
	echo "Created $hypr/config.lua (edit it: monitor, apps)"
else
	echo "Kept your existing $hypr/config.lua"
fi
install -m 755 "$here/bin/chrome-app" "$here/bin/add-app" "$bin/"

# Menu entries + audio-name rules for the default apps.
"$bin/add-app" "Netflix" https://www.netflix.com/ netflix >/dev/null
"$bin/add-app" "Disney+" https://www.disneyplus.com/ disney >/dev/null
"$bin/add-app" "Prime Video" https://www.primevideo.com/ primevideo >/dev/null

cat <<MSG

Installed. Next steps:
  1. Add the lines from examples/hyprland.lua to your Hyprland Lua config.
  2. hyprctl reload
  3. systemctl --user restart pipewire-pulse   (per-app audio names; see README first)
  4. Press SUPER+ALT+S.
MSG
