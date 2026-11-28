-- Add to your Hyprland Lua config (e.g. ~/.config/hypr/hyprland.lua).

local streaming_fs = require("streaming.fullscreen") -- sticky fullscreen (loads on require)
local hub = require("streaming.hub")                  -- tabbed hub

-- Open / focus the hub.
hl.bind("SUPER + ALT + S", function() hub.open() end, { description = "Streaming hub" })

-- Replace your fullscreen bind(s) with this one, so leaving fullscreen with the
-- keyboard is recognised as YOUR choice and not re-applied:
hl.bind("SUPER + F", function() streaming_fs.toggle() end, { description = "Fullscreen" })

-- Optional: make your close bind close the whole hub when a hub tab is focused
-- (anywhere else it closes the window as usual).
-- hl.bind("SUPER + Q", function() hub.close() end, { description = "Close window" })

-- Optional: one key per app (focuses its tab, or opens it).
-- hl.bind("SUPER + ALT + N", function() hub.app("netflix") end, { description = "Netflix" })

-- Optional: switch tabs (many setups already have group binds).
hl.bind("SUPER + CTRL + LEFT", hl.dsp.group.prev(), { description = "Previous tab" })
hl.bind("SUPER + CTRL + RIGHT", hl.dsp.group.next(), { description = "Next tab" })
