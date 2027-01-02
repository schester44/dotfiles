local constants = require("constants")
local colors = require("config.colors")

-- Sends Option shortcuts to the Moonlight stream or keeps them on the Mac
-- (arch/sunshine/README.md). Cmd+Shift+M, a rift binding, triggers EVENT to
-- switch between the two. While Moonlight is the front app and Option keys go
-- to the stream, rift is in its "moonlight" binding mode, which has no Option
-- shortcuts. rift has no per-app key bindings, so the switch happens here.
--
-- A tag right of the layout indicator shows where Option keys go while
-- Moonlight is in front. The choice is kept when you leave Moonlight.

local APP = "Moonlight"
local EVENT = "moonlight_toggle"

local front = false
local to_stream = true -- Option keys go to the stream by default
local applied = nil -- last mode sent to rift; nil forces the first apply

-- rift_spaces.lua moves this after rift_zoom, right of the layout indicator
local indicator = sbar.add("item", "moonlight_keys", {
	position = "left",
	drawing = false,
	icon = { drawing = false },
	label = {
		font = { style = "Bold", size = 10.0 },
		padding_left = 0,
		padding_right = 8,
	},
	background = { drawing = false },
	updates = true,
})

require("utils.bar_visibility").slide("moonlight_keys")

local function apply()
	indicator:set({
		drawing = front,
		label = {
			string = to_stream and "⌥ STREAM" or "⌥ MAC",
			color = to_stream and colors.light_blue or 0x66ffffff,
		},
	})
	local stream_mode = front and to_stream
	-- Only switch rift on a real change, so the layout pad isn't reset
	if stream_mode == applied then
		return
	end
	applied = stream_mode
	sbar.exec("rift-cli execute binding-mode " .. (stream_mode and "moonlight" or "default"))
end

sbar.add("event", EVENT)

indicator:subscribe(constants.events.FRONT_APP_SWITCHED, function(env)
	front = env.INFO == APP
	apply()
end)

indicator:subscribe(EVENT, function()
	if not front then
		return
	end
	to_stream = not to_stream
	apply()
end)
