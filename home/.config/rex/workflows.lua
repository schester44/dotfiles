-- Actions for moving between projects, worktrees, PRs and agent sessions.
local agents = require('lib.agents')
local git = require('lib.git')
local helpers = require('lib.helpers')
local terminal = require('lib.terminal')
local windows = require('lib.windows')

-- runs argv and returns trimmed stdout, or raises with its stderr
local function run(argv, opts)
	opts = opts or { timeout = 30 }
	local env = {}
	for k, v in pairs(helpers.ENV) do
		env[k] = v
	end
	for k, v in pairs(opts.env or {}) do
		env[k] = v
	end
	opts.env = env
	local r, err = rex.exec(argv, opts)
	if not r then
		error(err, 0)
	end
	if not r.ok then
		local msg = helpers.trim(r.stderr ~= "" and r.stderr or r.stdout)
		error(argv[1] .. ": " .. (msg ~= "" and msg or ("exit " .. tostring(r.code))), 0)
	end
	return helpers.trim(r.stdout)
end

-- runs a zsh function such as wt with the interactive config loaded. The
-- output goes nowhere visible, so WT_NO_OPEN stops wt opening tabs itself.
local function zsh(cmd, dir)
	return run({ "zsh", "-ic", cmd }, {
		cwd = dir,
		timeout = 300,
		env = { WT_NO_OPEN = "1" },
	})
end

local function basename(path)
	return path:match("([^/]+)/*$") or path
end

---------------------------------------------------------------------------
-- fork the agent session in this pane

rex.action({
	name = "fork_agent",
	title = "Fork Agent Session",
	description = "Fork the pi or Claude Code session in the focused pane into a new pane beside it.",
	keywords = "fork pi claude agent session branch",
	args = { tab = "boolean?" },
	run = function(ctx, args)
		local found = agents.current(ctx)
		if not found then
			error("no pi or Claude Code session in this pane", 0)
		end
		if found.empty then
			error("this pi session has no messages yet, so there's nothing to fork", 0)
		end
		local dir = found.cwd or terminal.cwd(ctx)
		local cmd = agents.fork_command(found)
		if args.tab then
			windows.open_tab(ctx, dir, cmd, { label = found.agent .. " fork" })
		else
			windows.open_pane(ctx, dir, cmd)
		end
	end,
})

---------------------------------------------------------------------------
-- project picker

-- zoxide's directories, most used first, as picker items
local function projects()
	local items = {}
	local out = run({ "zoxide", "query", "-l" }, { timeout = 5 })
	for path in out:gmatch("[^\n]+") do
		if #items >= 300 then
			break
		end
		if path ~= "/" and not path:match("/%.") or path:match("^" .. helpers.HOME .. "/%.dotfiles") then
			table.insert(items, {
				id = path,
				title = basename(path),
				subtitle = helpers.tilde(path),
				icon = "folder",
			})
		end
	end
	return items
end

rex.action({
	name = "open_project",
	title = "Open Project…",
	description = "Pick a directory zoxide knows and open nvim and pi there.",
	keywords = "project open zoxide directory folder workspace session",
	args = { session = "boolean?" },
	run = function(ctx, args)
		local dir = rex.ui.pick({
			title = args.session and "Open project in new session" or "Open project in new tab",
			placeholder = "Filter projects",
			items = projects(),
		})
		if dir == nil then
			return
		end
		local top = git.run(dir, "rev-parse", "--show-toplevel")
		local label = basename(top or dir)
		local layout = windows.workspace_layout(dir)
		if args.session then
			local existing = windows.find_session(label)
			if existing then
				return windows.show(existing)
			end
			windows.open_session(label, layout)
		else
			windows.goto_or_open_tab(ctx, label, layout)
		end
	end,
})

---------------------------------------------------------------------------
-- worktrees (wraps the wt zsh function)

-- the main checkout of the repo dir is in, or nil
local function repo_root(dir)
	local common = git.run(dir, "rev-parse", "--path-format=absolute", "--git-common-dir")
	return common and common:gsub("/%.git/?$", "") or nil
end

-- the repo's worktrees under ~/worktrees, as { path, branch }
local function wt_list(root)
	local list, path = {}, nil
	for line in (git.run(root, "worktree", "list", "--porcelain") or ""):gmatch("[^\n]+") do
		path = line:match("^worktree (.+)") or path
		local branch = line:match("^branch refs/heads/(.+)")
		if path and (branch or line == "detached") then
			table.insert(list, { path = path, branch = branch or "detached", main = path == root })
			path = nil
		end
	end
	return list
end

-- opens the worktree at path in a tab named after it, or switches to that tab
local function open_worktree(ctx, path, pi_args)
	return windows.goto_or_open_tab(ctx, basename(path), windows.workspace_layout(path, pi_args))
end

rex.action({
	name = "worktree",
	title = "Switch or Create Worktree…",
	category = "Worktree",
	description = "Switch to a worktree of this repo, or type a name to create one with wt new.",
	keywords = "worktree wt branch new switch checkout",
	run = function(ctx)
		local root = repo_root(terminal.cwd(ctx))
		if not root then
			error("not in a git repository", 0)
		end

		local items = {}
		for _, w in ipairs(wt_list(root)) do
			table.insert(items, {
				id = w.path,
				title = basename(w.path),
				subtitle = helpers.tilde(w.path),
				detail = w.main and "main checkout" or w.branch,
				icon = "branch",
			})
		end
		local choice = rex.ui.pick({
			title = "Worktree · " .. basename(root),
			placeholder = "Filter, or type a name for a new worktree",
			confirm = "Open",
			allow_other = true,
			items = items,
		})
		if choice == nil then
			return
		end

		if type(choice) == "table" then
			local name = helpers.trim(choice.text or ""):gsub("%s+", "-")
			if name == "" then
				return
			end
			zsh("wt new " .. helpers.shell_quote(name), root)
			choice = helpers.HOME .. "/worktrees/" .. basename(root) .. "/" .. name
		end
		open_worktree(ctx, choice)
	end,
})

rex.action({
	name = "worktree_delete",
	title = "Delete Worktree…",
	category = "Worktree",
	description = "Delete a worktree with wt delete, closing its tab.",
	keywords = "worktree wt delete remove clean",
	run = function(ctx)
		local root = repo_root(terminal.cwd(ctx))
		if not root then
			error("not in a git repository", 0)
		end
		local items = {}
		for _, w in ipairs(wt_list(root)) do
			if not w.main then
				table.insert(items, {
					id = w.path,
					title = basename(w.path),
					subtitle = w.branch,
					icon = "branch",
				})
			end
		end
		if #items == 0 then
			error("no worktrees to delete", 0)
		end
		local path = rex.ui.pick({ title = "Delete worktree", confirm = "Delete", items = items })
		if path == nil then
			return
		end
		local name = basename(path)
		local sure = rex.ui.pick({
			title = "Delete " .. name .. " and its branch?",
			items = { { id = "no", title = "Cancel" }, { id = "yes", title = "Delete " .. name } },
		})
		if sure ~= "yes" then
			return
		end

		-- close its tab first so nothing holds the directory open
		local tab = windows.find_tab(name)
		if tab then
			helpers.check(rex.session.close_window({ window_id = tab }))
		end
		-- wt delete asks with gum confirm; answer it on stdin
		run({ "zsh", "-ic", "wt delete " .. helpers.shell_quote(name) }, {
			cwd = root,
			timeout = 300,
			stdin = "y\n",
			env = { WT_NO_OPEN = "1" },
		})
	end,
})

---------------------------------------------------------------------------
-- PR review

local REVIEW_PROMPT = "Review PR #%d (%s). Read it with `gh pr view %d` and the diff against "
	.. "the merge base with %s. Report problems by severity with file:line references. "
	.. "Don't change any code."

rex.action({
	name = "review_pr",
	title = "Review Pull Request…",
	category = "Worktree",
	description = "Pick an open PR, check it out in a worktree, and open a diff tab and a pi reviewer.",
	keywords = "pr pull request review github gh diff",
	run = function(ctx)
		local root = repo_root(terminal.cwd(ctx))
		if not root then
			error("not in a git repository", 0)
		end

		local prs = rex.json.decode(run({
			"gh", "pr", "list", "--limit", "100",
			"--json", "number,title,headRefName,baseRefName,author,isDraft,reviewDecision,isCrossRepository",
		}, { cwd = root, timeout = 30 }))
		if not prs or #prs == 0 then
			error("no open pull requests", 0)
		end

		local items, by_id = {}, {}
		for _, pr in ipairs(prs) do
			local id = tostring(pr.number)
			by_id[id] = pr
			local state = pr.isDraft and "draft" or (pr.reviewDecision or ""):lower():gsub("_", " ")
			table.insert(items, {
				id = id,
				title = "#" .. id .. " " .. pr.title,
				subtitle = (pr.author and pr.author.login or "") .. " · " .. pr.headRefName,
				detail = state,
				icon = "branch",
			})
		end
		local id = rex.ui.pick({ title = "Review pull request", placeholder = "Filter PRs", items = items })
		if id == nil then
			return
		end
		local pr = by_id[id]
		if pr.isCrossRepository then
			error("#" .. id .. " is from a fork; wt co can't check it out", 0)
		end

		local mode = rex.ui.pick({
			title = "#" .. id .. " " .. pr.title,
			items = {
				{ id = "both", title = "Diff and pi reviewer", icon = "code" },
				{ id = "diff", title = "Diff only", icon = "document" },
			},
		})
		if mode == nil then
			return
		end

		-- 1. check the branch out in a worktree
		zsh("wt co " .. helpers.shell_quote(pr.headRefName), root)
		local path
		for _, w in ipairs(wt_list(root)) do
			if w.branch == pr.headRefName then
				path = w.path
			end
		end
		if not path then
			error("wt co didn't create a worktree for " .. pr.headRefName, 0)
		end

		-- 2. a tab with the diff against the merge base, and 3. a reviewer beside it
		local base = "origin/" .. pr.baseRefName
		local diff = terminal.layout(path, {
			"sh", "-c",
			"base=$(git merge-base HEAD " .. helpers.shell_quote(base) .. ') && exec nvim -c "DiffviewOpen $base"',
		}, "diff")
		local layout = diff
		if mode == "both" then
			local prompt = REVIEW_PROMPT:format(pr.number, pr.title, pr.number, base)
			layout = rex.layout.horizontal(0.6, diff, terminal.layout(path, { "pi", prompt }, "review"))
		end
		windows.goto_or_open_tab(ctx, "PR #" .. id, layout)
	end,
})
