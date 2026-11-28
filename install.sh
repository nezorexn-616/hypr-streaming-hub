#!/bin/sh
# Install hypr-streaming-hub for the current user. Safe to re-run: it never overwrites
# your config.lua, and it does not touch your Hyprland config or reload anything.
#   ./install.sh                 install
#   ./install.sh --close-button  also enable the optional ✕ button on the tab bar
set -eu
here=$(cd "$(dirname "$0")" && pwd)
hypr="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/streaming"
bin="$HOME/.local/bin"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"

close_button=false
case "${1:-}" in
	--close-button) close_button=true ;;
	"") ;;
	*) echo "usage: $0 [--close-button]" >&2; exit 2 ;;
esac

missing=""
for c in hyprctl google-chrome-stable playerctl; do
	command -v "$c" >/dev/null 2>&1 || missing="$missing $c"
done
[ -z "$missing" ] || echo "Warning: not found:$missing (see README, Requirements)"

mkdir -p "$hypr" "$bin" "$units"
cp "$here"/lua/streaming/apps.lua "$here"/lua/streaming/fullscreen.lua "$here"/lua/streaming/hub.lua "$hypr/"
if [ ! -f "$hypr/config.lua" ]; then
	cp "$here/lua/streaming/config.example.lua" "$hypr/config.lua"
	echo "Created $hypr/config.lua (edit it: monitor, apps)"
else
	echo "Kept your existing $hypr/config.lua (compare it with lua/streaming/config.example.lua for new options)"
fi
install -m 755 "$here/bin/chrome-app" "$here/bin/add-app" \
	"$here/bin/streaming-fs-guard" "$here/bin/streaming-meta-watch" "$bin/"

# Menu entries + audio-name rules for the default apps.
"$bin/add-app" "Netflix" https://www.netflix.com/ netflix >/dev/null
"$bin/add-app" "Disney+" https://www.disneyplus.com/ disney >/dev/null
"$bin/add-app" "Prime Video" https://www.primevideo.com/ primevideo >/dev/null

# Watcher for the "next episode" detection of sticky fullscreen.
install -m 644 "$here/systemd/streaming-meta-watch.service" "$units/"
if $close_button; then
	install -m 755 "$here/bin/streaming-hub-close" "$bin/"
	install -m 644 "$here/systemd/streaming-hub-close.service" "$units/"
fi
if command -v systemctl >/dev/null 2>&1; then
	systemctl --user daemon-reload
	systemctl --user enable --now streaming-meta-watch.service
	if $close_button; then systemctl --user enable --now streaming-hub-close.service; fi
fi

cat <<MSG

Installed. Next steps:
  1. Add the lines from examples/hyprland.lua to your Hyprland Lua config.
  2. hyprctl reload
  3. systemctl --user restart pipewire-pulse   (per-app audio names; see README first)
  4. Press SUPER+ALT+S.
MSG
