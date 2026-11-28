#!/bin/sh
# Remove hypr-streaming-hub. Keeps your config.lua and the app profiles (logins) unless
# you pass --purge. Remove the lines you added to your Hyprland config yourself.
set -eu
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
purge=false; [ "${1:-}" = "--purge" ] && purge=true

for u in streaming-meta-watch.service streaming-hub-close.service; do
	systemctl --user disable --now "$u" 2>/dev/null || true
	rm -f "$cfg/systemd/user/$u"
done
systemctl --user daemon-reload 2>/dev/null || true

for b in chrome-app add-app streaming-fs-guard streaming-meta-watch streaming-hub-close; do
	rm -f "$HOME/.local/bin/$b"
done
rm -f "$cfg/hypr/streaming/apps.lua" "$cfg/hypr/streaming/fullscreen.lua" "$cfg/hypr/streaming/hub.lua"
rm -f "$data"/applications/chrome-app-*.desktop

if $purge; then
	rm -rf "$cfg/hypr/streaming" "$data/chrome-apps"
	rm -f "$cfg/pipewire/pipewire-pulse.conf.d/50-chrome-apps.conf"
	echo "Removed everything, including config.lua, app logins and audio rules."
else
	echo "Removed. Kept: $cfg/hypr/streaming/config.lua, $data/chrome-apps/ (logins),"
	echo "  $cfg/pipewire/pipewire-pulse.conf.d/50-chrome-apps.conf. Use --purge to remove them too."
fi
