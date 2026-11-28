-- Shared helpers: load the user config and recognise app windows by class.

local M = {}

M.config = require("streaming.config")

-- Chrome --app windows get the class "chrome-<host>_<path with / as _>-Default",
-- e.g. https://www.netflix.com/ -> chrome-www.netflix.com__-Default (a port is dropped).
local function class_for(url)
	local host, path = url:match("^https?://([^/]+)(.*)$")
	if not host then return nil end
	host = host:gsub(":%d+$", "")
	if path == "" then path = "/" end
	return "chrome-" .. host .. "_" .. path:gsub("/", "_") .. "-Default"
end

M.by_class = {}
for i, app in ipairs(M.config.apps) do
	app.index = i
	app.class = app.class or class_for(app.url)
	M.by_class[app.class] = app
end

-- Returns the app entry for a window, or nil if it is not one of ours.
function M.of(w)
	return w and w.class and M.by_class[w.class] or nil
end

return M
