local git = require('lib.git')
local helpers = require('lib.helpers')
local terminal = require('lib.terminal')
local windows = require('lib.windows')
local input = require('lib.input')

windows.float_action({
	name = "scratch_float",
	title = "Scratch Terminal",
	keywords = "scratch terminal float",
})

windows.toggle_float_action({
	name = "lazygit_float",
	title = "Lazygit",
	keywords = "git lazygit float",
	command = { "lazygit" },
})

rex.action({
	name = "balance_and_finish",
	title = "Balance Splits",
	run = function()
		rex.client.queue("pane.balance")
		rex.client.queue("client.mode.exit")
	end,
})

rex.action({
	name = "new_named_session",
	title = "New Named Session…",
	keywords = "session new name",
	run = function(ctx)
		local answer, err = rex.ui.input({
			title = "New session name",
			placeholder = "leave empty for a generated name",
			confirm = "Create",
		})
		if err ~= nil or answer == nil then
			return -- cancelled
		end
		if type(answer) == "table" then
			if answer.cancelled then
				return
			end
			answer = answer.text
		end

		windows.open_session(helpers.trim(answer or ""), terminal.layout(terminal.cwd(ctx)))
	end,
})

rex.action({
	name = "new_agent",
	title = "New Agent",
	args = { tab = "boolean?" },
	run = function(ctx, args)
		local dir = terminal.cwd(ctx)
		if args.tab then
			windows.open_tab(ctx, dir, { "pi" })
		else
			windows.open_pane(ctx, dir, { "pi" })
		end
	end,
})

rex.action({
	name = "file_manager",
	title = "File Manager (yazi)",
	keywords = "files finder yazi browse",
	args = { tab = "boolean?" },
	run = function(ctx, args)
		local dir = terminal.cwd(ctx)
		if args.tab then
			windows.open_tab(ctx, dir, { "yazi" })
		else
			windows.open_pane(ctx, dir, { "yazi" })
		end
	end,
})

-- the repo's worktrees, with top's own worktree first
local function worktrees(top)
	local items = {}
	local path
	for line in (git.run(top, "worktree", "list", "--porcelain") or ""):gmatch("[^\n]+") do
		path = line:match("^worktree (.+)") or path
		local branch = line:match("^branch refs/heads/(.+)")
		if path and (branch or line == "detached") then
			local item = { id = path, title = branch or "detached", subtitle = helpers.tilde(path), icon = "branch" }
			table.insert(items, path == top and 1 or #items + 1, item)
			path = nil
		end
	end
	return items
end

-- what to compare dir against: the default branch, origin's and the upstream
local function diff_choices(dir, branch)
	local origin_default = git.run(dir, "rev-parse", "--abbrev-ref", "origin/HEAD") -- "origin/main"
	local default = origin_default and origin_default:gsub("^origin/", "") or "main"
	local upstream = git.run(dir, "rev-parse", "--abbrev-ref", "@{upstream}")

	local choices, seen = {}, {}
	local function vs(ref)
		if ref and not seen[ref] and ref ~= branch and git.run(dir, "rev-parse", "--verify", "--quiet", ref) then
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
	return choices
end

-- an nvim command run after finding the merge base with ref as $base
local function from_merge_base(ref, nvim_cmd)
	return {
		"sh",
		"-c",
		"base=$(git merge-base HEAD " .. helpers.shell_quote(ref) .. ') && exec nvim -c "' .. nvim_cmd .. '"',
	}
end

rex.action({
	name = "diffview",
	title = "Diffview",
	keywords = "git diff review worktree",
	run = function(ctx)
		local here = terminal.cwd(ctx)
		local top = git.run(here, "rev-parse", "--show-toplevel")
		if not top then
			return windows.open_tab(ctx, here, { "nvim", "-c", "DiffviewOpen" })
		end

		-- step 1: which worktree (this one first)
		local dir = top
		local items = worktrees(top)
		if #items > 1 then
			dir = rex.ui.pick({ title = "Worktree", items = items })
			if dir == nil then
				return
			end
		end

		-- step 2: what to compare the worktree against
		local branch = git.run(dir, "branch", "--show-current") or ""
		local id = rex.ui.pick({
			title = branch ~= "" and ("Diff " .. branch) or "Diff",
			items = diff_choices(dir, branch),
		})
		if id == nil then
			return
		end

		local kind, ref = id:match("^(%w+):?(.*)$")
		if kind == "base" then
			windows.open_tab(ctx, dir, from_merge_base(ref, "DiffviewOpen $base"))
		elseif kind == "history" then
			windows.open_tab(ctx, dir, from_merge_base(ref, "DiffviewFileHistory --range=$base..HEAD"))
		else
			windows.open_tab(ctx, dir, { "nvim", "-c", "DiffviewOpen" })
		end
	end,
})

rex.action({
	name = "open_editor",
	title = "Open Editor",
	run = function(ctx)
		windows.open_pane(ctx, terminal.cwd(ctx), { "sh", "-c", 'exec "${EDITOR:-nvim}"' })
	end,
})

rex.action({
	name = "smart_resize",
	title = "Resize Pane (nvim-aware)",
	args = { direction = "string" },
	repeats = true,
	run = function(ctx, args)
		input.resize(ctx, args.direction)
	end,
})
