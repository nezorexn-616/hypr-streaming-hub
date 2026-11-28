-- hypr-streaming-hub configuration.
-- install.sh copies this file to ~/.config/hypr/streaming/config.lua (only if it does not exist yet).
-- Edit THAT copy; updates never overwrite it.

local home = os.getenv("HOME")

return {
	-- Launcher used to open each app in its own Chrome instance (see bin/chrome-app).
	launcher = home .. "/.local/bin/chrome-app",

	-- Monitor where the hub opens (see `hyprctl monitors`). nil = the focused monitor.
	monitor = nil, -- e.g. "DP-2"

	-- Apps, in tab order. `slug` names the Chrome profile and the audio stream id,
	-- `url` is what the app window opens. The window class is derived from the URL.
	apps = {
		{ slug = "netflix",    name = "Netflix",     url = "https://www.netflix.com/" },
		{ slug = "disney",     name = "Disney+",     url = "https://www.disneyplus.com/" },
		{ slug = "primevideo", name = "Prime Video", url = "https://www.primevideo.com/" },
	},

	-- Sticky fullscreen: once YOU go fullscreen, put the window back if the site drops it
	-- (Disney+ / Prime do that when the next episode starts).
	sticky_fullscreen = true,
	refullscreen_delay_ms = 150,

	-- Delay before grouping a freshly opened window (Chrome sets its final class a bit late).
	group_delay_ms = 400,
}
