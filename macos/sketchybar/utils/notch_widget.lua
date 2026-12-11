-- A bar chip whose click drops a panel out of the notch (helpers/notch_panel.swift).
-- See PANELS.md.
--
--   local notch_widget = require("utils.notch_widget")
--   local chip = notch_widget.new("agents", { side = "left", icon = {...} })  -- click opens the panel
--   local chip = notch_widget.new("spotify", {                                -- hover opens it,
--   	side = "right", icon = {...}, open_on = "hover", on_click = playpause,  -- click acts
--   })
--   chip:set({ drawing = true, ... })          -- a notch_chip (utils/notch_chip.lua)
--   notch_widget.toggle("spotify")             -- what the click does; keyboard shortcuts
--                                              -- run `notch_panel toggle spotify` (Karabiner)
--
-- The panel's content comes from panels/<name>.json (a command to run) or from
-- ~/.cache/sketchybar/panels/<name>.json (a file the widget rewrites).

local notch_chip = require("utils.notch_chip")
local visibility = require("utils.bar_visibility")

local M = {}

local SRC = os.getenv("CONFIG_DIR") .. "/helpers/notch_panel.swift"
M.BIN = os.getenv("HOME") .. "/.cache/sketchybar/notch_panel"
M.CONTENT_DIR = os.getenv("HOME") .. "/.cache/sketchybar/panels"

local function sh(s)
	return "'" .. (tostring(s):gsub("'", "'\\''")) .. "'"
end
M.sh = sh

-- Build the panel host when its source is newer than the binary (restarting a
-- running one), then make sure it's resident. It holds a lock, so extra starts exit.
sbar.exec(string.format(
	"mkdir -p %s; if [ %s -nt %s ]; then pkill -xf %s; swiftc -O -swift-version 5 %s -o %s; fi; %s >/dev/null 2>&1 &",
	sh(M.CONTENT_DIR), sh(SRC), sh(M.BIN), sh(M.BIN), sh(SRC), sh(M.BIN), sh(M.BIN)
))

-- A panel hangs off the bar; when the bar hides, so does the panel
visibility.on_change(function(hidden)
	if hidden then
		sbar.exec(sh(M.BIN) .. " hide")
	end
end)

function M.toggle(name)
	sbar.exec(sh(M.BIN) .. " toggle " .. sh(name))
end

-- Pointing at a hover chip this long opens its panel (passing over it doesn't)
local HOVER_DWELL = 0.2

-- opts: notch_chip options (side, icon, label, update_freq), plus
--   open_on  "click" (default): clicking toggles the panel
--            "hover": pointing at the chip opens it; the panel then covers the
--            chip, so its doc's top-level `action` handles clicks there
--   on_click for hover chips: what a click does (e.g. on a display without a
--            notch, where the panel doesn't cover the chip)
function M.new(name, opts)
	local chip = notch_chip.new(name, opts)
	if opts.open_on == "hover" then
		local generation = 0
		chip:on_hover(function()
			generation = generation + 1
			local pending = generation
			-- start a command panel's fetch now, so it opens around fresh content
			sbar.exec(sh(M.BIN) .. " prefetch " .. sh(name))
			sbar.delay(HOVER_DWELL, function()
				if pending == generation then
					sbar.exec(sh(M.BIN) .. " show " .. sh(name) .. " --hover")
				end
			end)
		end, function()
			generation = generation + 1
		end)
		if opts.on_click then
			chip:on_click(opts.on_click)
		end
	else
		chip:on_click(function()
			M.toggle(name)
		end)
	end
	return chip
end

return M
