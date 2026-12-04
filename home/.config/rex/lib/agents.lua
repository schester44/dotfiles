-- Finding the coding agent (pi or Claude Code) running in a pane, and the
-- session it has open.
local helpers = require('lib.helpers')

local M = {}

local TERM = "com.superlogical.terminal"

-- reads a whole file, or nil
local function read(path)
	local f = io.open(path)
	if not f then
		return nil
	end
	local s = f:read("*a")
	f:close()
	return s
end

-- the pids of the pane's foreground process and its child (the shell),
-- most specific first
local function pids(ctx)
	local p = rex.block.call(TERM, "process", { block_id = ctx.block_id })
	local out = {}
	if p and p.foreground and p.foreground.pid then
		table.insert(out, { pid = p.foreground.pid, proc = p.foreground })
	end
	if p and p.child and p.child.pid and (#out == 0 or out[1].pid ~= p.child.pid) then
		table.insert(out, { pid = p.child.pid, proc = p.child })
	end
	return out
end

-- pi writes ~/.pi/agent/run/<pid>.json (extension session-pidfile.ts)
local function pi_session(pid)
	local s = read(helpers.HOME .. "/.pi/agent/run/" .. pid .. ".json")
	local j = s and rex.json.decode(s)
	if j and j.sessionFile then
		-- pi writes the file with the first message; until then there's nothing to fork
		local f = io.open(j.sessionFile)
		local empty = f == nil or f:read(1) == nil
		if f then
			f:close()
		end
		return { agent = "pi", session = j.sessionFile, cwd = j.cwd, empty = empty }
	end
end

-- Claude Code writes ~/.claude/sessions/<pid>.json
local function claude_session(pid)
	local s = read(helpers.HOME .. "/.claude/sessions/" .. pid .. ".json")
	local j = s and rex.json.decode(s)
	if j and j.sessionId then
		return { agent = "claude", session = j.sessionId, cwd = j.cwd }
	end
end

-- the agent running in the focused pane, as { agent, session, cwd }, or nil
function M.current(ctx)
	for _, p in ipairs(pids(ctx)) do
		local found = pi_session(p.pid) or claude_session(p.pid)
		if found then
			found.cwd = found.cwd or p.proc.cwd
			return found
		end
	end
	return nil
end

-- the command that starts a fork of found
function M.fork_command(found)
	if found.agent == "pi" then
		return { "pi", "--fork", found.session }
	end
	return { "claude", "--resume", found.session, "--fork-session" }
end

return M
