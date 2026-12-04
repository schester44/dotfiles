local TERM = "com.superlogical.terminal"
local SHELL = "com.superlogical.terminal.shell"
local HOME = os.getenv("HOME")

---------------------------------------------------------------------------
-- helpers

local function trim(s)
	return (s:gsub("%s+$", ""))
end

local function git(dir, ...)
	local r = rex.exec({ "git", "-C", dir, ... }, { timeout = 10 })
	if r and r.ok then
		return trim(r.stdout)
	end
	return nil
end

local function shell_quote(s)
	return "'" .. s:gsub("'", [['\'']]) .. "'"
end

local function tilde(path)
	if path:sub(1, #HOME) == HOME then
		return "~" .. path:sub(#HOME + 1)
	end
	return path
end

-- the focused pane's foreground process, or nil
local function foreground(ctx)
	local p = rex.block.call(TERM, "process", { block_id = ctx.block_id })
	return p and p.foreground or nil
end

local function is_vim(ctx)
	local fg = foreground(ctx)
	return fg ~= nil and fg.name ~= nil and fg.name:match("^n?vim") ~= nil
end

-- the focused pane's working directory
local function cwd(ctx)
	local fg = foreground(ctx)
	if fg and fg.cwd then
		return fg.cwd
	end
	local r = rex.block.call(TERM, "pwd", { block_id = ctx.block_id })
	if r and r.pwd then
		return (r.pwd:gsub("^file://[^/]*", ""))
	end
	return HOME
end

local function terminal(dir, command)
	return rex.layout.block({
		flavor = SHELL,
		options = { cwd = dir, command = command, interactive = command ~= nil },
	})
end

-- best-fit split direction, as pane.split.auto: divide the pane's longer side
local function split_direction(ctx)
	local s = rex.block.call(TERM, "size", { block_id = ctx.block_id })
	if s and s.columns and s.rows and s.cell_width_px and s.cell_height_px then
		if s.rows * s.cell_height_px > s.columns * s.cell_width_px then
			return "vertical"
		end
	end
	return "horizontal"
end

-- a new pane beside (or below) the focused one, whichever fits best
local function open_pane(ctx, dir, command)
	local _, err = rex.session.new_split({
		anchor_id = ctx.block_id,
		direction = split_direction(ctx),
		side = "after",
		focus = true,
		layout = terminal(dir, command),
	})
	if err ~= nil then
		error(err, 0)
	end
end

local function open_tab(dir, command)
	local _, err = rex.session.new_window({ layout = terminal(dir, command) })
	if err ~= nil then
		error(err, 0)
	end
end

rex.bind("cmd+shift+k", "session.new")
rex.bind("ctrl+cmd+h", "pane.split.left")
rex.bind("ctrl+cmd+j", "pane.split.down")
rex.bind("ctrl+cmd+k", "pane.split.up")
rex.bind("ctrl+cmd+l", "pane.split.right")
rex.bind("ctrl+enter", "pane.zoom")
rex.bind("cmd+shift+a", "pane.view_activity")

rex.bind("cmd+shift+s", "session.new.on_host")

rex.bind("ctrl+a>s", "session.rename")
rex.bind("ctrl+a>t", "client.tab.rename")
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

rex.mode("resize", { exclusive = true })
rex.bind("ctrl+a>r", "client.mode.enter", { name = "resize" })
-- resize/h, j, k, l are bound to smart_resize, below

rex.action({
	name = "balance_and_finish",
	title = "Balance Splits",
	run = function()
		rex.client.queue("pane.balance")
		rex.client.queue("client.mode.exit")
	end,
})

rex.bind("resize/=", "balance_and_finish")

rex.action({
	name = "new_agent",
	title = "New Agent",
	args = { tab = "boolean?" },
	run = function(ctx, args)
		local dir = cwd(ctx)
		if args.tab then
			open_tab(dir, { "pi" })
		else
			open_pane(ctx, dir, { "pi" })
		end
	end,
})

rex.bind("cmd+i", "new_agent")
rex.bind("cmd+shift+i", "new_agent", { tab = true })

rex.action({
	name = "open_editor",
	title = "Open Editor",
	run = function(ctx)
		open_pane(ctx, cwd(ctx), { "sh", "-c", 'exec "${EDITOR:-nvim}"' })
	end,
})
rex.bind("cmd+e", "open_editor")


local DIRS = { h = "left", j = "down", k = "up", l = "right" }
local KEYS = { left = "h", down = "j", up = "k", right = "l" }

for key, dir in pairs(DIRS) do
	rex.bind("ctrl+" .. key, function(ctx)
		if is_vim(ctx) then
			return false -- falls through to nvim
		end

		rex.session.focus_direction({ direction = dir })
		return true
	end)
end

rex.action({
	name = "smart_resize",
	title = "Resize Pane (nvim-aware)",
	args = { direction = "string" },
	repeats = true,
	run = function(ctx, args)
		if is_vim(ctx) then
			rex.client.queue("pane.send_key", { key = "alt+" .. KEYS[args.direction] })
		else
			rex.client.queue("pane.resize", { direction = args.direction })
		end
	end,
})
-- In resize mode (ctrl+a r), not on alt+hjkl: Rift takes those keys before
-- Rex sees them. nvim still gets alt+hjkl, sent by smart_resize.
for key, dir in pairs(DIRS) do
	rex.bind("resize/" .. key, "smart_resize", { direction = dir })
end


rex.action({
	name = "diffview",
	title = "Diffview",
	run = function(ctx)
		local here = cwd(ctx)
		local top = git(here, "rev-parse", "--show-toplevel")
		if not top then
			return open_tab(here, { "nvim", "-c", "DiffviewOpen" })
		end

		-- step 1: which worktree (this one first)
		local worktrees = {}
		local path
		for line in (git(top, "worktree", "list", "--porcelain") or ""):gmatch("[^\n]+") do
			path = line:match("^worktree (.+)") or path
			local branch = line:match("^branch refs/heads/(.+)")
			if path and (branch or line == "detached") then
				local item = { id = path, title = branch or "detached", subtitle = tilde(path), icon = "branch" }
				table.insert(worktrees, path == top and 1 or #worktrees + 1, item)
				path = nil
			end
		end
		local dir = top
		if #worktrees > 1 then
			dir = rex.ui.pick({ title = "Worktree", items = worktrees })
			if dir == nil then
				return
			end
		end

		-- step 2: what to compare the worktree against
		local branch = git(dir, "branch", "--show-current") or ""
		local origin_default = git(dir, "rev-parse", "--abbrev-ref", "origin/HEAD") -- "origin/main"
		local default = origin_default and origin_default:gsub("^origin/", "") or "main"
		local upstream = git(dir, "rev-parse", "--abbrev-ref", "@{upstream}")

		local choices, seen = {}, {}
		local function vs(ref)
			if ref and not seen[ref] and ref ~= branch and git(dir, "rev-parse", "--verify", "--quiet", ref) then
				seen[ref] = true
				table.insert(choices, { id = "base:" .. ref, title = "Changes vs " .. ref })
			end
		end
		vs(default)
		vs(origin_default)
		vs(upstream)
		table.insert(choices, { id = "uncommitted", title = "Uncommitted changes" })
		if #choices > 1 then
			local ref = choices[1].id:gsub("^base:", "")
			table.insert(choices, { id = "history:" .. ref, title = "Commits since " .. ref })
		end

		local id = rex.ui.pick({ title = branch ~= "" and ("Diff " .. branch) or "Diff", items = choices })
		if id == nil then
			return
		end
		local kind, ref = id:match("^(%w+):?(.*)$")
		if kind == "base" then
			open_tab(dir, {
				"sh",
				"-c",
				"base=$(git merge-base HEAD " .. shell_quote(ref) .. ') && exec nvim -c "DiffviewOpen $base"',
			})
		elseif kind == "history" then
			open_tab(dir, {
				"sh",
				"-c",
				"base=$(git merge-base HEAD "
				.. shell_quote(ref)
				.. ') && exec nvim -c "DiffviewFileHistory --range=$base..HEAD"',
			})
		else
			open_tab(dir, { "nvim", "-c", "DiffviewOpen" })
		end
	end,
})
rex.bind("cmd+d", "diffview")
