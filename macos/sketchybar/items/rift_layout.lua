local constants = require("constants")
local colors = require("config.colors")

-- Minimal indicator for the active workspace's rift layout mode.
-- Sits after the spaces pill; dim, small, just there when you need it.
-- A "ZOOM" tag appears next to it when a window on the active workspace is
-- fullscreened (Alt+Enter, toggle-fullscreen-within-gaps).

local short_names = {
	traditional = "tile",
	bsp = "bsp",
	master_stack = "mstr",
	scrolling = "scrl",
	stack = "stck",
	floating = "flt",
}

local layout = sbar.add("item", "rift_layout", {
	position = "left",
	icon = { drawing = false },
	label = {
		string = "",
		font = { size = 11.0 },
		color = 0x66ffffff,
		padding_left = 8,
		padding_right = 8,
	},
	background = { drawing = false },
	updates = true,
})

local zoom = sbar.add("item", "rift_zoom", {
	position = "left",
	drawing = false,
	icon = { drawing = false },
	label = {
		string = "ZOOM",
		font = { style = "Bold", size = 10.0 },
		color = colors.yellow,
		padding_left = 0,
		padding_right = 8,
	},
	background = { drawing = false },
})

require("utils.bar_visibility").slide("rift_layout", "rift_zoom")

-- `query layout` defaults to the active workspace. Prints "<mode> <zoomed>".
local QUERY = "rift-cli query layout | jq -r '\"\\(.mode) \\([.. | objects | select(.is_fullscreen or .is_fullscreen_within_gaps)] | length > 0)\"'"

local function refresh()
	sbar.exec(QUERY, function(out)
		local mode, zoomed = out:match("^%s*(%S+)%s+(%S+)")
		if not mode then
			return
		end
		layout:set({ label = { string = short_names[mode] or mode } })
		zoom:set({ drawing = zoomed == "true" })
	end)
end

refresh()

layout:subscribe(constants.events.RIFT_LAYOUT_CHANGED, refresh)
layout:subscribe(constants.events.WORKSPACE_CHANGED, refresh)
layout:subscribe(constants.events.RIFT_WINDOWS_CHANGED, refresh)
