local colors = require("config.colors")
local icons = require("config.icons")
local constants = require("constants")
local visibility = require("utils.bar_visibility")
local style = require("config.styles").get()

-- Workspace indicators for rift (rift-cli + jq)

local QUERY = "rift-cli query workspaces"
local INIT_QUERY = QUERY .. [[ 2>/dev/null | jq -r 'arrays | .[] | "\(.name)|\(.is_active)"']]

-- Zoom (Alt+Enter, toggle-fullscreen-within-gaps): the active workspace's
-- button gets a yellow background; the ZOOM tag lives in rift_layout.lua.
-- `query layout` defaults to the active workspace; prints
-- "<workspace index> <zoomed>".
local ZOOM_QUERY = "rift-cli query layout | jq -r '\"\\(.workspace_id) \\([.. | objects | select(.is_fullscreen or .is_fullscreen_within_gaps)] | length > 0)\"'"
local ACTIVE_BG = 0x40FFFFFF
local ZOOM_BG = (colors.yellow & 0x00FFFFFF) | 0x80000000

local spaces = {} -- name -> item
local names_by_index = {} -- zero-based rift index -> name
local active_name = nil
local zoomed = {} -- name -> bool, last known; only the active workspace is queried

local function paint(name)
	local space = spaces[name]
	if not space then
		return
	end
	local selected = name == active_name
	local zoom = selected and zoomed[name]
	space:set({
		icon = {
			highlight = selected,
		},
		label = { highlight = selected },
		background = { color = zoom and ZOOM_BG or (selected and ACTIVE_BG or 0x00000000) },
	})
end

local function refresh_zoom()
	sbar.exec(ZOOM_QUERY, function(out)
		local idx, z = out:match("^%s*(%d+)%s+(%S+)")
		local name = idx and names_by_index[tonumber(idx)]
		if not name then
			return
		end
		zoomed[name] = z == "true"
		paint(name)
	end)
end

-- Add app icons and hide if empty + unfocused
local function add_windows(space, space_name)
	local cmd = QUERY .. " | jq -r '.[] | select(.name == \"" .. space_name .. "\") | .windows[].app_name'"

	sbar.exec(cmd, function(windows)
		local icon_line = ""

		for app in windows:gmatch("[^\r\n]+") do
			local icon = icons[app] or icons["Default"]
			icon_line = icon_line .. " " .. icon
		end

		local label_text = icon_line == "" and "—" or icon_line
		local padding = icon_line == "" and 8 or 12

		sbar.animate("tanh", 10, function()
			space:set({
				label = {
					string = label_text,
					padding_right = padding,
				},
			})
		end)

		local should_draw = icon_line ~= "" or space_name == active_name

		space:set({
			drawing = should_draw,
		})
	end)
end

local function create_spaces(workspaces)
	local space_names = {}

	for i, ws in ipairs(workspaces) do
		local space_name = ws.name
		local index = i - 1 -- rift workspace indices are zero-based
		table.insert(space_names, "space." .. space_name)
		visibility.slide("space." .. space_name)
		local is_first = i == 1
		local is_last = i == #workspaces

		names_by_index[index] = space_name
		if ws.active then
			active_name = space_name
		end

		local space = sbar.add("item", "space." .. space_name, {
			icon = {
				string = space_name,
				color = colors.white,
				highlight_color = colors.white,
				highlight = ws.active,
				padding_left = 12,
				padding_right = 0,
			},
			label = {
				font = "sketchybar-app-font:Regular:14.0",
				string = "",
				color = 0xbbffffff,
				highlight_color = colors.white,
				highlight = ws.active,
				y_offset = -1,
				padding_right = is_last and 0 or 14,
			},
			background = {
				color = ws.active and 0x40FFFFFF or 0x00000000,
				corner_radius = style.space_highlight.corner_radius,
				height = style.space_highlight.height,
			},
			click_script = "rift-cli execute workspace switch " .. index,
			padding_left = is_first and 4 or 2,
			padding_right = is_last and 4 or 2,
			drawing = false, -- hide by default until checked
			updates = true,
		})

		spaces[space_name] = space
		add_windows(space, space_name)

		space:subscribe(constants.events.WORKSPACE_CHANGED, function(env)
			active_name = env.FOCUSED_WORKSPACE
			paint(space_name)

			-- rift's event doesn't carry PREV_WORKSPACE, so refresh every space
			add_windows(space, space_name)
		end)

		space:subscribe(constants.events.RIFT_WINDOWS_CHANGED, function()
			add_windows(space, space_name)
		end)

		space:subscribe("mouse.clicked", function()
			sbar.animate("tanh", 8, function()
				space:set({
					background = { shadow = { distance = 0 } },
					y_offset = -4,
					padding_left = 10,
					padding_right = 0,
				})
				space:set({
					background = { shadow = { distance = 4 } },
					y_offset = 0,
					padding_left = 4,
					padding_right = 4,
				})
			end)
		end)
	end

	-- Add bracket around all spaces for pill-shaped container
	sbar.add("bracket", "spaces_bracket", space_names, {
		background = {
			color = style.bracket.color,
			corner_radius = style.bracket.corner_radius,
			height = style.bracket.height,
		},
	})

	visibility.slide("spaces_bracket")

	-- One query per event for the zoom state, not one per space
	local zoom_watcher = sbar.add("item", "rift_zoom.watcher", { drawing = false, updates = true })
	zoom_watcher:subscribe({
		constants.events.WORKSPACE_CHANGED,
		constants.events.RIFT_WINDOWS_CHANGED,
		constants.events.RIFT_LAYOUT_CHANGED,
	}, refresh_zoom)
	refresh_zoom()

	-- Spaces are created async, so items added by later files (rift_layout,
	-- moonlight_keys) end up left of them; reorder once the strip exists.
	sbar.exec(
		"sketchybar --move rift_layout after '"
			.. space_names[#space_names]
			.. "' --move rift_zoom after rift_layout --move moonlight_keys after rift_zoom"
	)
end

-- launchd can start SketchyBar before Rift has any workspaces to report.
-- Retry with backoff instead of creating an empty strip that never recovers.
local function init_spaces(delay)
	sbar.exec(INIT_QUERY, function(output)
		local workspaces = {}
		for line in output:gmatch("[^\r\n]+") do
			local name, active = line:match("^(.+)|(%a+)$")
			if name and (active == "true" or active == "false") then
				table.insert(workspaces, { name = name, active = active == "true" })
			end
		end

		if #workspaces > 0 then
			create_spaces(workspaces)
		else
			sbar.exec("sleep " .. delay, function()
				init_spaces(math.min(delay * 2, 10))
			end)
		end
	end)
end

init_spaces(1)
