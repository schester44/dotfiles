-- What Rex brings back when its server restarts. pi and Claude Code come back
-- through Rex's built-in rules; these add the rest of the usual layout.
--
-- rex.set arrived after 0.1.0-preview.21, so older servers skip this file.
if not rex.set or not rex.match then
	return
end

-- nvim reports `nvim -S <session file>` itself (nvim/lua/config/rex-resume.lua).
-- Trust only files in its session directory: -S runs the file as a script.
rex.set("resume.trust.nvim", {
	command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
})

-- lazygit doesn't report, so Rex detects it from the pane's foreground process.
rex.set("resume.trust.lazygit", {
	command = { "lazygit" },
	detect = true,
})
