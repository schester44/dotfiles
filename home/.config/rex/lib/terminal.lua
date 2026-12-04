-- Querying terminal blocks and building new ones.
local helpers = require('lib.helpers')

local M = {}

local TERM = "com.superlogical.terminal"
local SHELL = "com.superlogical.terminal.shell"

function M.foreground(ctx)
	local p = rex.block.call(TERM, "process", { block_id = ctx.block_id })
	return p and p.foreground or nil
end

function M.is_vim(ctx)
	local fg = M.foreground(ctx)
	return fg ~= nil and fg.name ~= nil and fg.name:match("^n?vim") ~= nil
end

-- the focused pane's working directory
function M.cwd(ctx)
	local fg = M.foreground(ctx)
	if fg and fg.cwd then
		return fg.cwd
	end

	local r = rex.block.call(TERM, "pwd", { block_id = ctx.block_id })
	if r and r.pwd then
		return helpers.url_path(r.pwd)
	end

	return helpers.HOME
end

-- the focused pane's size: columns, rows, cell_width_px, cell_height_px
function M.size(ctx)
	return rex.block.call(TERM, "size", { block_id = ctx.block_id })
end

-- a layout for a new shell block; runs command instead of a shell if given
function M.layout(dir, command, label)
	return rex.layout.block({
		flavor = SHELL,
		label = label,
		options = { cwd = dir, command = command, interactive = command ~= nil },
	})
end

return M
