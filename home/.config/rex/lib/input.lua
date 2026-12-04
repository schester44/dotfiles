-- Key handling that depends on what runs in the focused pane.
local terminal = require('lib.terminal')

local M = {}

-- vim-style keys and the directions they map to
M.DIRECTIONS = { h = "left", j = "down", k = "up", l = "right" }
M.KEYS = { left = "h", down = "j", up = "k", right = "l" }

-- a key handler that moves focus in dir, or lets nvim have the key
function M.navigate(dir)
	return function(ctx)
		if terminal.is_vim(ctx) then
			return false -- falls through to nvim
		end
		rex.session.focus_direction({ direction = dir })
		return true
	end
end

-- resizes the pane, or sends alt+hjkl so nvim resizes its own split
function M.resize(ctx, dir)
	if terminal.is_vim(ctx) then
		rex.client.queue("pane.send_key", { key = "alt+" .. M.KEYS[dir] })
	else
		rex.client.queue("pane.resize", { direction = dir })
	end
end

return M
