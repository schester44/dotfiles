local constants = require("constants")

-- While Moonlight is the front app, put rift in its empty "moonlight" binding
-- mode so Option shortcuts reach the streamed desktop (arch/sunshine/README.md).
-- rift has no per-app key bindings, so the switch happens here. Karabiner's
-- Option+A/S/C panels exclude Moonlight in karabiner.json.

local APP = "Moonlight"
local active = false

local watcher = sbar.add("item", "moonlight_keys.watcher", { drawing = false, updates = true })

watcher:subscribe(constants.events.FRONT_APP_SWITCHED, function(env)
	local front = env.INFO == APP
	-- Only act on entering or leaving Moonlight, so the layout pad isn't reset
	if front == active then
		return
	end
	active = front
	sbar.exec("rift-cli execute binding-mode " .. (front and "moonlight" or "default"))
end)
