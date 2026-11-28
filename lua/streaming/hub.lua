-- Streaming hub: all configured apps in one Hyprland group (tabs), on one monitor.
-- Each tab is still its own Chrome instance, so DRM, per-app audio names and
-- sticky fullscreen keep working.

local apps = require("streaming.apps")
local cfg = apps.config

local M = {}

local active = false -- only group new windows after the hub was opened
local timers = {}
local launched = {}  -- slug -> os.time() of the last launch (avoids duplicate windows)
local LAUNCH_HOLD_S = 12

local function sel(a) return "address:" .. a end

local function quote(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local function windows()
	local r = {}
	for _, w in ipairs(hl.get_windows()) do
		local app = apps.of(w)
		if app then r[app.slug] = w end
	end
	return r
end

local function hub_group()
	for _, w in pairs(windows()) do
		if w.group then return w.group, w end
	end
	return nil
end

local function hub_workspace()
	local _, w = hub_group()
	if w and w.workspace then return w.workspace.id end
	local m = cfg.monitor and hl.get_monitor(cfg.monitor)
	if m and m.active_workspace then return m.active_workspace.id end
	local ws = hl.get_active_workspace()
	return ws and ws.id
end

-- After `hyprctl reload` Lua state is lost: if the group already exists, stay active.
active = hub_group() ~= nil

local function join(w)
	local ws = hub_workspace()
	if ws and (not w.workspace or w.workspace.id ~= ws) then
		hl.dispatch(hl.dsp.window.move({ workspace = ws, window = sel(w.address) }))
	end
	if w.group then return end
	local g = hub_group()
	if g then
		-- Keep the tab order of `apps`: insert after the tabs that come before this one.
		local mine = apps.of(w).index
		local pos = 1
		for _, m in ipairs(g.members or {}) do
			local other = apps.of(m)
			if other and other.index < mine then pos = pos + 1 end
		end
		if not pcall(g.add, g, w, pos) then g:add(w) end
	else
		hl.dispatch(hl.dsp.focus({ window = sel(w.address) }))
		hl.dispatch(hl.dsp.group.toggle())
	end
end

-- Chrome takes a few seconds to show a window. Pressing the key again meanwhile must
-- not start a second copy. CHROME_APP_WAIT makes chrome-app wait for a profile that is
-- still shutting down (launching into it would be silently lost).
local function launch(app)
	local t = launched[app.slug]
	if t and os.time() - t < LAUNCH_HOLD_S then return end
	launched[app.slug] = os.time()
	hl.dispatch(hl.dsp.exec_cmd("CHROME_APP_WAIT=8 " .. table.concat({
		quote(cfg.launcher), quote(app.slug), quote(app.url), quote(app.icon or ("chrome-app-" .. app.slug)),
	}, " ")))
end

-- Open the hub: launch missing apps, gather the open ones, focus the hub workspace.
function M.open()
	active = true
	local open = windows()
	for _, app in ipairs(cfg.apps) do
		local w = open[app.slug]
		if w then
			join(hl.get_window(sel(w.address)) or w)
		else
			launch(app)
		end
	end
	local ws = hub_workspace()
	if ws then hl.dispatch(hl.dsp.focus({ workspace = ws })) end
end

-- Focus one app (its tab, if it is in the hub), or launch it if it is not open.
function M.app(slug)
	for _, app in ipairs(cfg.apps) do
		if app.slug == slug then
			local w = windows()[slug]
			if w then hl.dispatch(hl.dsp.focus({ window = sel(w.address) })) else launch(app) end
			return
		end
	end
end

-- Close every window of the hub, wherever the focus is.
function M.close_hub()
	local g = hub_group()
	local list = g and g.members or {}
	if #list == 0 then
		list = {}
		for _, w in pairs(windows()) do list[#list + 1] = w end
	end
	for _, m in ipairs(list) do
		hl.dispatch(hl.dsp.window.close({ window = sel(m.address) }))
	end
end

-- For your "close window" bind: on a hub tab it closes the whole hub, like one app;
-- anywhere else it is the normal close.
function M.close()
	local w = hl.get_active_window()
	-- With the pointer on an empty monitor Hyprland still reports the last window of
	-- ANOTHER monitor as active: close nothing then.
	local ws = hl.get_active_workspace()
	if not w or (ws and w.workspace and w.workspace.id ~= ws.id) then return end
	if apps.of(w) and w.group then
		for _, m in ipairs(w.group.members or {}) do
			hl.dispatch(hl.dsp.window.close({ window = sel(m.address) }))
		end
		return
	end
	hl.dispatch(hl.dsp.window.close())
end

-- With group.auto_group (on by default) Hyprland puts into the focused group any window
-- that opens or is moved onto that workspace. Keep other windows out of the hub.
local function evict(a)
	local v = hl.get_window(sel(a))
	if not v or apps.of(v) or not v.group then return end
	for _, m in ipairs(v.group.members or {}) do
		if apps.of(m) then
			-- Same as the "move out of group" dispatcher. (HL.Group:remove left the window
			-- half attached to the tiling tree, which later showed up as a ghost gap.)
			if not pcall(hl.dispatch, hl.dsp.window.move({ out_of_group = true, window = sel(a) })) then
				pcall(v.group.remove, v.group, v)
			end
			return
		end
	end
end

local function sweep()
	local g = hub_group()
	if not g then return end
	for _, m in ipairs(g.members or {}) do
		if m.address and not apps.of(m) then evict(m.address) end
	end
end

local function sweep_soon()
	if timers.sweep then return end
	timers.sweep = hl.timer(function()
		timers.sweep = nil
		pcall(sweep)
	end, { timeout = 150, type = "oneshot" })
end

if cfg.keep_others_out ~= false then
	hl.on("window.move_to_workspace", sweep_soon)
	hl.on("window.active", sweep_soon)
end

hl.on("window.open", function(w)
	if not w or not w.address then return end
	local a = w.address
	-- Chrome sets its final class a bit after the window opens: decide later.
	timers[a] = hl.timer(function()
		timers[a] = nil
		local v = hl.get_window(sel(a))
		if not v then return end
		local app = apps.of(v)
		if not app then
			if cfg.keep_others_out ~= false then evict(a) end
			return
		end
		launched[app.slug] = nil -- it showed up: it may be launched again once closed
		if active then join(v) end
	end, { timeout = cfg.group_delay_ms or 400, type = "oneshot" })
end)

-- Switching tabs pauses the tab you leave (needs playerctl; Chrome publishes each
-- instance as the MPRIS player chromium.instance<pid>).
if cfg.pause_on_tab_switch ~= false then
	local prev = nil -- { address, pid, in_hub }
	hl.on("window.active", function(w)
		local mine = w and apps.of(w)
		if mine and w.group and prev and prev.in_hub and prev.address ~= w.address then
			hl.dispatch(hl.dsp.exec_cmd("playerctl -p chromium.instance" .. tostring(prev.pid) .. " pause"))
		end
		if w then
			prev = { address = w.address, pid = w.pid, in_hub = (mine and w.group) and true or false }
		end
	end)
end

hl.on("window.close", function()
	-- When the last app closes the hub switches off, so opening one app alone later
	-- does not get it grouped.
	timers.close = hl.timer(function()
		timers.close = nil
		if next(windows()) == nil then active = false end
	end, { timeout = 200, type = "oneshot" })
end)

return M
