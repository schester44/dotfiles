-- Opening panes, tabs, sessions and floating layers.
local helpers = require('lib.helpers')
local terminal = require('lib.terminal')

local M = {}

-- split below when the pane is taller than wide (in pixels), else beside
local function split_direction(ctx)
	local s = terminal.size(ctx)
	if s and s.columns and s.rows and s.cell_width_px and s.cell_height_px then
		if s.rows * s.cell_height_px > s.columns * s.cell_width_px then
			return "vertical"
		end
	end
	return "horizontal"
end

-- a new pane beside (or below) the focused one, whichever fits best
function M.open_pane(ctx, dir, command)
	helpers.check(rex.session.new_split({
		anchor_id = ctx.block_id,
		direction = split_direction(ctx),
		side = "after",
		focus = true,
		layout = terminal.layout(dir, command),
	}))
end

-- shows window_id of session_id in the app that ran the action
function M.show(session_id, window_id)
	rex.client.queue("session.select", { session_id = session_id, window_id = window_id })
end

-- a new tab built from layout (or a terminal at dir running command).
-- Returns the new window's id and block ids.
function M.open_tab(ctx, dir, command, opts)
	opts = opts or {}
	return helpers.check(rex.session.new_window({
		layout = opts.layout or terminal.layout(dir, command),
		window_label = opts.label,
	}))
end

-- the layout for working in dir: nvim on the left, pi on the right.
-- pi_args are extra arguments for pi, such as an opening prompt.
function M.workspace_layout(dir, pi_args)
	local pi = { "pi" }
	for _, a in ipairs(pi_args or {}) do
		table.insert(pi, a)
	end
	return rex.layout.horizontal(
		0.5,
		terminal.layout(dir, { "nvim" }, "nvim"),
		terminal.layout(dir, pi, "pi")
	)
end

-- the window in this session labelled label, or nil
function M.find_tab(label)
	local view = helpers.check(rex.session.view({}))
	for _, w in ipairs(view.windows or {}) do
		if w.label == label then
			return w.window_id
		end
	end
	return nil
end

-- switches to the tab labelled label, or opens layout there. Returns true if
-- it opened a new tab.
function M.goto_or_open_tab(ctx, label, layout)
	local existing = M.find_tab(label)
	if existing then
		M.show(ctx.session_id, existing)
		return false
	end
	M.open_tab(ctx, nil, nil, { layout = layout, label = label })
	return true
end

-- a new session labelled label with one tab built from layout, shown in the app
function M.open_session(label, layout)
	local s = helpers.check(rex.call("session.create", {
		label = label,
		initial_windows = { { layout = layout, window_label = label } },
	}))
	M.show(s.session_id)
	return s
end

-- the session labelled label, or nil
function M.find_session(label)
	local r = helpers.check(rex.call("session.list", {}))
	for _, s in ipairs(r.sessions or {}) do
		if s.label == label then
			return s.session_id
		end
	end
	return nil
end

-- a floating layer over the window; bounds are { x, y, width, height } fractions
function M.open_float(dir, command, bounds, label)
	helpers.check(rex.session.new_layer({
		bounds = bounds or { 0.05, 0.05, 0.9, 0.9 },
		layout = terminal.layout(dir, command, label),
		focus = true,
	}))
end

-- registers an action that opens spec.command in a float at the focused cwd
function M.float_action(spec)
	rex.action({
		name = spec.name,
		title = spec.title,
		keywords = spec.keywords,
		run = function(ctx)
			M.open_float(terminal.cwd(ctx), spec.command, spec.bounds)
		end,
	})
end

-- the floating layer in the focused block's window that holds a block
-- labelled label, or nil
local function find_float(ctx, label)
	local view = helpers.check(rex.session.view({}))
	for _, w in ipairs(view.windows or {}) do
		local here, found = false, nil
		for _, layer in ipairs(w.layers or {}) do
			for _, b in ipairs(layer.blocks or {}) do
				here = here or b.block_id == ctx.block_id
				if layer.kind == "floating" and b.label == label then
					found = layer.layer_id
				end
			end
		end
		if here then
			return found
		end
	end
	return nil
end

-- registers an action that opens spec.command in a float at the focused cwd,
-- or closes that float if this window already has one
function M.toggle_float_action(spec)
	local label = "float:" .. spec.name
	rex.action({
		name = spec.name,
		title = spec.title,
		keywords = spec.keywords,
		run = function(ctx)
			local layer_id = find_float(ctx, label)
			if layer_id then
				helpers.check(rex.session.close_layer({ layer_id = layer_id }))
			else
				M.open_float(terminal.cwd(ctx), spec.command, spec.bounds, label)
			end
		end,
	})
end

return M
