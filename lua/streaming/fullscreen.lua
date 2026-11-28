-- Sticky fullscreen for streaming apps.
--
-- Windows open normally. When the user goes fullscreen (the site's button, or the
-- toggle() bind) the window is "pinned": if the site later drops fullscreen by itself
-- (Disney+ / Prime Video do it on every new episode) it is put back right away.
--
-- Leaving for real:
--   * the toggle() bind, or Esc;
--   * the player's own exit button. A site leaves fullscreen the same way whether you
--     clicked its button or the next episode started, but clicking needs the mouse:
--     if there was mouse or keyboard activity in the last `activity_ms`, the exit is
--     taken as yours. One exception: if the video changes a few seconds around that
--     exit (you clicked the "next episode" thumbnail), bin/streaming-fs-guard calls
--     M.reopen() and fullscreen comes back. That part needs playerctl and the
--     streaming-meta-watch user service (install.sh sets both up).

local apps = require("streaming.apps")
local cfg = apps.config

local M = {}

local pinned = {}    -- address -> true: the user wants this window fullscreen
local user_exit = {} -- address -> true: the next exit was requested by the user
local timers = {}    -- keep references so the GC does not collect pending timers

local function sel(a) return "address:" .. a end

local function shell_quote(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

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

-- Called by bin/streaming-fs-guard when an exit turned out to be an episode change.
function M.reopen(a)
	local v = hl.get_window(sel(a))
	if v and (v.fullscreen or 0) == 0 then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", window = sel(a) }))
	end
end

-- Recent user activity (pointer moved or key pressed), on a clock of our own.
local activity_ms = cfg.activity_ms or 3000
local detect_exit = cfg.detect_player_exit ~= false and activity_ms > 0
local STEP_MS = 200
local clock, last_activity = 0, -1e9

if detect_exit then
	local prev = hl.get_cursor_pos()
	timers.activity = hl.timer(function()
		clock = clock + STEP_MS
		local c = hl.get_cursor_pos()
		if c and prev and (c.x ~= prev.x or c.y ~= prev.y) then last_activity = clock end
		prev = c
	end, { timeout = STEP_MS, type = "repeat" })
	hl.on("input.keyboard.key", function() last_activity = clock end)
end

local function user_was_active()
	return detect_exit and clock - last_activity <= activity_ms
end

local function restore(a)
	timers[a] = nil
	local v = hl.get_window(sel(a))
	if not v or not pinned[a] or (v.fullscreen or 0) ~= 0 then return end
	-- Inside a group (the hub): if another tab is now active, fullscreen moved to it.
	-- Fighting over it makes the screen flicker between tabs, so let it go.
	local g = v.group
	local other_tab = g and g.current and g.current.address ~= a
	if other_tab or (v.workspace and v.workspace.has_fullscreen) then
		pinned[a] = nil
		return
	end
	hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", window = sel(a) }))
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

		if user_was_active() then
			-- The player's exit button... or the "next episode" thumbnail. Let it go; if the
			-- video changes in the next seconds, the guard calls M.reopen().
			pinned[a] = nil
			if cfg.guard then
				hl.dispatch(hl.dsp.exec_cmd(table.concat({
					shell_quote(cfg.guard), shell_quote(a), shell_quote(w.pid),
				}, " ")))
			end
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
