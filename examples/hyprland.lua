-- Add to your Hyprland Lua config (e.g. ~/.config/hypr/hyprland.lua).

local streaming_fs = require("streaming.fullscreen") -- sticky fullscreen (loads on require)
local hub = require("streaming.hub")                  -- tabbed hub

-- Open / focus the hub.
hl.bind("SUPER + ALT + S", function() hub.open() end, { description = "Streaming hub" })

-- Replace your fullscreen bind(s) with this one, so leaving fullscreen with the
-- keyboard is recognised as YOUR choice and not re-applied:
hl.bind("SUPER + F", function() streaming_fs.toggle() end, { description = "Fullscreen" })

-- Optional: switch tabs (many setups already have group binds).
hl.bind("SUPER + CTRL + LEFT", hl.dsp.group.prev(), { description = "Previous tab" })
hl.bind("SUPER + CTRL + RIGHT", hl.dsp.group.next(), { description = "Next tab" })
