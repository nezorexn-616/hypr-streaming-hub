-- Streaming hub: all configured apps in one Hyprland group (tabs), on one monitor.
-- Each tab is still its own Chrome instance, so DRM, per-app audio names and
-- sticky fullscreen keep working.

local apps = require("streaming.apps")
local cfg = apps.config

local M = {}

local active = false -- only group new windows after the hub was opened
local timers = {}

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
	local sel = "address:" .. w.address
	local ws = hub_workspace()
	if ws and (not w.workspace or w.workspace.id ~= ws) then
		hl.dispatch(hl.dsp.window.move({ workspace = ws, window = sel }))
	end
	if w.group then return end
	local g = hub_group()
	if g then
		g:add(w)
	else
		hl.dispatch(hl.dsp.focus({ window = sel }))
		hl.dispatch(hl.dsp.group.toggle())
	end
end

local function quote(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

-- Open the hub: launch missing apps, gather the open ones, focus the hub workspace.
function M.open()
	active = true
	local open = windows()
	for _, app in ipairs(cfg.apps) do
		local w = open[app.slug]
		if w then
			join(hl.get_window("address:" .. w.address) or w)
		else
			hl.dispatch(hl.dsp.exec_cmd(table.concat({
				quote(cfg.launcher), quote(app.slug), quote(app.url), quote(app.icon or ("chrome-app-" .. app.slug)),
			}, " ")))
		end
	end
	local ws = hub_workspace()
	if ws then hl.dispatch(hl.dsp.focus({ workspace = ws })) end
end

hl.on("window.open", function(w)
	if not active or not apps.of(w) then return end
	local a = w.address
	timers[a] = hl.timer(function()
		timers[a] = nil
		local v = hl.get_window("address:" .. a)
		if v then join(v) end
	end, { timeout = cfg.group_delay_ms or 400, type = "oneshot" })
end)

hl.on("window.close", function()
	-- When the last app closes the hub switches off, so opening one app alone later
	-- does not get it grouped.
	timers.close = hl.timer(function()
		timers.close = nil
		if next(windows()) == nil then active = false end
	end, { timeout = 200, type = "oneshot" })
end)

return M
