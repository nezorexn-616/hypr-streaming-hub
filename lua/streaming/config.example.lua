-- hypr-streaming-hub configuration.
-- install.sh copies this file to ~/.config/hypr/streaming/config.lua (only if it does not exist yet).
-- Edit THAT copy; updates never overwrite it. Apply changes with `hyprctl reload`.

local home = os.getenv("HOME")

return {
	-- Launcher used to open each app in its own Chrome instance (see bin/chrome-app).
	launcher = home .. "/.local/bin/chrome-app",

	-- Monitor where the hub opens (see `hyprctl monitors`). nil = the focused monitor.
	monitor = nil, -- e.g. "DP-2"

	-- Apps, in tab order. `slug` names the Chrome profile and the audio stream id,
	-- `url` is what the app window opens. The window class is derived from the URL.
	-- Add more with `add-app` (see README).
	apps = {
		{ slug = "netflix",    name = "Netflix",     url = "https://www.netflix.com/" },
		{ slug = "disney",     name = "Disney+",     url = "https://www.disneyplus.com/" },
		{ slug = "primevideo", name = "Prime Video", url = "https://www.primevideo.com/" },
	},

	-- Sticky fullscreen: once YOU go fullscreen, put the window back if the site drops it
	-- (Disney+ / Prime do that when the next episode starts).
	sticky_fullscreen = true,
	refullscreen_delay_ms = 150,

	-- Let the player's own "exit fullscreen" button work: an exit with mouse or keyboard
	-- activity in the last `activity_ms` counts as yours. Set false to only allow
	-- leaving with your fullscreen bind or Esc.
	detect_player_exit = true,
	activity_ms = 3000,
	-- Puts fullscreen back if the video changes right after such an exit ("next episode"
	-- thumbnail). Needs playerctl + streaming-meta-watch.service. nil = disabled.
	guard = home .. "/.local/bin/streaming-fs-guard",

	-- Pause the tab you leave when switching tabs in the hub (needs playerctl).
	pause_on_tab_switch = true,

	-- Keep other windows out of the hub (group.auto_group would add them to it).
	keep_others_out = true,

	-- Delay before grouping a freshly opened window (Chrome sets its final class a bit late).
	group_delay_ms = 400,
}
