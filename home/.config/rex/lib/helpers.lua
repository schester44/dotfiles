-- Plain string, path and error helpers. No Rex calls.
local M = {}

local HOME = os.getenv("HOME")

M.HOME = HOME

-- The Rex server runs with launchd's PATH (/usr/bin:/bin:...), which misses
-- Homebrew and user tools. Pass this as rex.exec's env so commands find them.
M.ENV = {
	PATH = table.concat({
		HOME .. "/.local/bin",
		HOME .. "/.pi/agent/bin",
		"/opt/homebrew/bin",
		"/opt/homebrew/sbin",
		"/usr/local/bin",
		"/usr/bin",
		"/bin",
		"/usr/sbin",
		"/sbin",
	}, ":"),
}

function M.trim(s)
	return (s:gsub("%s+$", ""))
end

function M.shell_quote(s)
	return "'" .. s:gsub("'", [['\'']]) .. "'"
end

function M.tilde(path)
	if path:sub(1, #HOME) == HOME then
		return "~" .. path:sub(#HOME + 1)
	end
	return path
end

-- strips the file://host prefix from a file URL
function M.url_path(url)
	return (url:gsub("^file://[^/]*", ""))
end

-- raises err (if set) for rex calls that return (result, err)
function M.check(result, err)
	if err ~= nil then
		error(err, 0)
	end
	return result
end

return M
