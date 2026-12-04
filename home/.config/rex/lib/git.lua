local helpers = require('lib.helpers')

local M = {}

-- runs git in dir and returns trimmed stdout, or nil on failure
function M.run(dir, ...)
	local r = rex.exec({ "git", "-C", dir, ... }, { timeout = 10, env = helpers.ENV })
	if r and r.ok then
		return helpers.trim(r.stdout)
	end
	return nil
end

return M
