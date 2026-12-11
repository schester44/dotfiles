local input = require('lib.input')

rex.bind("cmd+s", "scratch_float")
rex.bind("cmd+g", "lazygit_float")

rex.bind("cmd+shift+k", "new_named_session")
rex.bind("ctrl+cmd+h", "pane.split.left")
rex.bind("ctrl+cmd+j", "pane.split.down")
rex.bind("ctrl+cmd+k", "pane.split.up")
rex.bind("ctrl+cmd+l", "pane.split.right")
rex.bind("ctrl+enter", "pane.zoom")
rex.bind("cmd+shift+a", "pane.view_activity")

rex.bind("cmd+shift+s", "session.new.on_host")

rex.bind("ctrl+a>k", "session.rename")
rex.bind("ctrl+a>t", "client.tab.rename")
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

rex.mode("resize", { exclusive = true })
rex.bind("ctrl+a>r", "client.mode.enter", { name = "resize" })

rex.bind("cmd+i", "new_agent")
rex.bind("cmd+shift+i", "new_agent", { tab = true })
rex.bind("alt+cmd+i", "fork_agent")
rex.bind("alt+shift+cmd+i", "fork_agent", { tab = true })

rex.bind("cmd+o", "file_manager")
rex.bind("cmd+shift+o", "file_manager", { tab = true })

-- ctrl+a w: worktrees
rex.bind("ctrl+a>w>w", "worktree")
rex.bind("ctrl+a>w>d", "worktree_delete")
rex.bind("ctrl+a>w>r", "review_pr")

rex.bind("cmd+e", "open_editor")
rex.bind("cmd+m", "pane.minimize_floating") -- hide/show the float; replaces macOS minimize window
rex.bind("cmd+d", "diffview")
rex.bind("resize/=", "balance_and_finish")

for key, dir in pairs(input.DIRECTIONS) do
	rex.bind("ctrl+" .. key, input.navigate(dir))
end

-- On ctrl+shift+hjkl and in resize mode (ctrl+a r), not on alt+hjkl: Rift
-- takes those keys before Rex sees them. nvim still gets alt+hjkl, sent by
-- smart_resize through pane.send_key, which Rift doesn't see.
for key, dir in pairs(input.DIRECTIONS) do
	rex.bind("ctrl+shift+" .. key, "smart_resize", { direction = dir })
	rex.bind("resize/" .. key, "smart_resize", { direction = dir })
end
