-- Sticky fullscreen for streaming apps.
--
-- Windows open normally. When the user goes fullscreen (the site's button, or the
-- toggle() bind) the window is "pinned": if the site later drops fullscreen by itself
-- (Disney+ / Prime Video do it on every new episode) it is put back right away.
-- Leaving for real: the toggle() bind, or Esc while the site is in its own fullscreen.

local apps = require("streaming.apps")
local cfg = apps.config

local M = {}

local pinned = {}    -- address -> true: the user wants this window fullscreen
local user_exit = {} -- address -> true: the next exit was requested by the user
local timers = {}    -- keep references so the GC does not collect pending timers

-- After `hyprctl reload` Lua state is lost: re-pin windows that are already fullscreen.
for _, w in ipairs(hl.get_windows()) do
	if apps.of(w) and (w.fullscreen or 0) ~= 0 then pinned[w.address] = true end
end

-- Use this instead of the plain fullscreen dispatcher in your fullscreen binds.
function M.toggle()
	local w = hl.get_active_window()
	if apps.of(w) and (w.fullscreen or 0) ~= 0 then
		user_exit[w.address] = true
	end
	hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen" }))
end

local function restore(a)
	timers[a] = nil
	local v = hl.get_window("address:" .. a)
	if not v or not pinned[a] or (v.fullscreen or 0) ~= 0 then return end
	-- Inside a group (the hub): if another tab is now active, fullscreen moved to it.
	-- Fighting over it makes the screen flicker between tabs, so let it go.
	local g = v.group
	local other_tab = g and g.current and g.current.address ~= a
	if other_tab or (v.workspace and v.workspace.has_fullscreen) then
		pinned[a] = nil
		return
	end
	hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", window = "address:" .. a }))
end

if cfg.sticky_fullscreen ~= false then
	hl.on("window.fullscreen", function(w)
		if not apps.of(w) then return end
		local a = w.address

		if (w.fullscreen or 0) ~= 0 then
			pinned[a] = true
			user_exit[a] = nil
			return
		end

		if not pinned[a] then return end
		if user_exit[a] or hl.is_key_down("Escape") then
			pinned[a], user_exit[a] = nil, nil
			return
		end

		-- The site left fullscreen on its own: restore it once things settle.
		timers[a] = hl.timer(function() restore(a) end,
			{ timeout = cfg.refullscreen_delay_ms or 150, type = "oneshot" })
	end)

	hl.on("window.close", function(w)
		if w and w.address then
			pinned[w.address], user_exit[w.address], timers[w.address] = nil, nil, nil
		end
	end)
end

return M
