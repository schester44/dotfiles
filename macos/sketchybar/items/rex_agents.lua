local colors = require("config.colors")
local notch_chip = require("utils.notch_chip")
local notch_widget = require("utils.notch_widget")

-- Agents running in Rex (Claude Code, pi, anything reporting OSC 7501 status),
-- across every session. helpers/rex_agents.py watches Rex's event stream,
-- writes STATE and triggers EVENT.
-- The chip is a 3x3 grid, one dot per agent: amber working, red needs you,
-- blue unread, grey quiet (drawn by the helper).
-- Clicking (or ⌥A, via Karabiner) drops the agent list out of the notch: the
-- helper also writes the panel's content (utils/notch_widget.lua, PANELS.md).
-- Left of the notch on notched displays, a pill by the clock elsewhere (utils/notch_chip.lua).

local HELPERS = os.getenv("CONFIG_DIR") .. "/helpers"
local CACHE = os.getenv("HOME") .. "/.cache/sketchybar"
local WATCHER = HELPERS .. "/rex_agents.py"
local STATE = CACHE .. "/rex_agents.json"
local EVENT = "rex_agents_change"
-- The grid image's size in points (helpers/rex_agents.py: GRID * DOT + (GRID - 1) * GAP)
local GRID_W = 15.5

sbar.add("event", EVENT)

local chip = notch_widget.new("rex_agents", {
	side = "left",
	icon = {
		string = "",
		background = { drawing = true, color = colors.transparent, border_width = 0, image = { drawing = true, scale = 0.5 } },
	},
	label = { color = colors.white },
})

-- Place the grid (see notch_chip.ICON_PAD): a fixed icon.width includes the
-- icon's paddings, and the image sits at the item's origin + image.padding_left.
local function icon_slot(pad, lift)
	return {
		width = math.ceil(pad + GRID_W + notch_chip.ICON_PAD.after),
		background = { image = { padding_left = pad, y_offset = -lift } },
	}
end
chip.pill:set({ icon = icon_slot(notch_chip.ICON_PAD.pill, 0) })
chip.notch:set({ icon = icon_slot(notch_chip.ICON_PAD.left, notch_chip.LIFT) })
chip.rest.icon.width = icon_slot(notch_chip.ICON_PAD.left, 0).width

local sh = notch_widget.sh

local function update()
	sbar.exec("cat " .. sh(STATE) .. " 2>/dev/null", function(state)
		if type(state) ~= "table" or not state.agents or #state.agents == 0 then
			chip:set({ drawing = false })
			return
		end
		chip:set({
			drawing = true,
			icon = { background = { image = { string = state.icon } } },
		})
	end)
end

chip:subscribe({ EVENT, "forced", "system_woke" }, update)
-- Icon only: the drawer carries the summary (an expanding label beside the
-- image looked jumpy, as the image moves on whole points and the text doesn't)
chip:set_collapsed(true)

-- The watcher outlives config reloads; it holds a lock, so extra starts just exit
sbar.exec("/usr/bin/python3 -I " .. sh(WATCHER) .. " >/dev/null 2>&1 &")
update()
