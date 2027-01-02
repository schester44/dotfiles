local M = {}
local theme = require("theme").theme

function M.apply(config)
	local wezterm = require("wezterm")
	local act = wezterm.action

	local resize_mode = require("keymaps.resize")

	config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 3000 }

	resize_mode.apply(config, "resize_pane")

	local shell = os.getenv("SHELL") or "/bin/zsh"

	-- Run a command through a login, interactive shell. The GUI's own PATH is
	-- the bare system one: ~/.zprofile adds Homebrew (nvim) and ~/.zshrc adds
	-- ~/.local/bin (pi).
	local function interactive(command)
		return { args = { shell, "-lic", command } }
	end

	local rename_workspace = act.PromptInputLine({
		description = wezterm.format({
			{ Attribute = { Intensity = "Bold" } },
			{ Foreground = { Color = theme.alert } },
			{ Text = " Rename workspace name:" },
		}),
		---@diagnostic disable-next-line: unused-local
		action = wezterm.action_callback(function(window, pane, line)
			if line then
				wezterm.mux.rename_workspace(wezterm.mux.get_active_workspace(), line)
			end
		end),
	})

	local rename_tab = act.PromptInputLine({
		description = wezterm.format({
			{ Attribute = { Intensity = "Bold" } },
			{ Foreground = { Color = theme.alert } },
			{ Text = " New tab name:" },
		}),
		---@diagnostic disable-next-line: unused-local
		action = wezterm.action_callback(function(window, pane, line)
			if line then
				window:active_tab():set_title(line)
			end
		end),
	})

	-- split toward whichever side leaves the larger panes
	local split_auto = wezterm.action_callback(function(window, pane)
		local dim = pane:get_dimensions()
		local direction = dim.pixel_width >= dim.pixel_height and "Right" or "Down"
		window:perform_action(act.SplitPane({ direction = direction }), pane)
	end)

	-- One key per action. WezTerm's own defaults are off, so this table is
	-- the whole keymap (plus smart-splits' ctrl+hjkl below). Keys match Rex
	-- (~/.config/rex/init.lua); a Rex session is a WezTerm workspace.
	config.disable_default_key_bindings = true

	config.keys = {
		-- workspaces
		{ key = "k", mods = "CMD", action = act.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }) },
		{ key = "k", mods = "CMD|SHIFT", action = act.SwitchToWorkspace },
		{ key = "s", mods = "LEADER", action = rename_workspace },

		-- windows
		{ key = "n", mods = "CMD|SHIFT", action = act.SpawnWindow },
		{ key = "f", mods = "CTRL|CMD", action = act.ToggleFullScreen },

		-- tabs (cmd+1..9 go to, ctrl+cmd+1..8 move: added below)
		{ key = "t", mods = "CMD", action = act.SpawnTab("CurrentPaneDomain") },
		{ key = "w", mods = "CMD|SHIFT", action = act.CloseCurrentTab({ confirm = true }) },
		{ key = "Tab", mods = "CTRL", action = act.ActivateTabRelative(1) },
		{ key = "Tab", mods = "CTRL|SHIFT", action = act.ActivateTabRelative(-1) },
		{ key = "t", mods = "LEADER", action = rename_tab },

		-- panes (ctrl+hjkl focus: smart-splits, below)
		{ key = "Enter", mods = "CMD", action = split_auto },
		{ key = "h", mods = "CTRL|CMD", action = act.SplitPane({ direction = "Left" }) },
		{ key = "j", mods = "CTRL|CMD", action = act.SplitPane({ direction = "Down" }) },
		{ key = "k", mods = "CTRL|CMD", action = act.SplitPane({ direction = "Up" }) },
		{ key = "l", mods = "CTRL|CMD", action = act.SplitPane({ direction = "Right" }) },
		{ key = "w", mods = "CMD", action = act.CloseCurrentPane({ confirm = true }) },
		{ key = "Enter", mods = "CTRL", action = act.TogglePaneZoomState },
		{ key = "r", mods = "LEADER", action = act.ActivateKeyTable({ name = "resize_pane", one_shot = false }) },
		{ key = "=", mods = "LEADER", action = wezterm.action_callback(require("keymaps.balance").balance) },
		{ key = "m", mods = "LEADER", action = act.PaneSelect({ mode = "SwapWithActiveKeepFocus" }) },

		-- agent, editor and diff, in the focused pane's directory
		{ key = "i", mods = "CMD", action = act.SplitPane({ direction = "Right", command = interactive("pi") }) },
		{ key = "i", mods = "CMD|SHIFT", action = act.SpawnCommandInNewTab(interactive("pi")) },
		{
			key = "e",
			mods = "CMD",
			action = act.SplitPane({ direction = "Right", command = interactive('exec "${EDITOR:-nvim}"') }),
		},
		{ key = "d", mods = "CMD", action = act.SpawnCommandInNewTab(interactive("exec nvim -c DiffviewOpen")) },

		-- clipboard, copy mode, search
		{ key = "c", mods = "CMD", action = act.CopyTo("Clipboard") },
		{ key = "v", mods = "CMD", action = act.PasteFrom("Clipboard") },
		{ key = "c", mods = "CMD|SHIFT", action = act.ActivateCopyMode },
		{ key = "f", mods = "CMD", action = act.Search("CurrentSelectionOrEmptyString") },

		-- scrollback
		{ key = "UpArrow", mods = "CMD", action = act.ScrollToPrompt(-1) },
		{ key = "DownArrow", mods = "CMD", action = act.ScrollToPrompt(1) },
		{ key = "PageUp", mods = "CMD", action = act.ScrollByPage(-1) },
		{ key = "PageDown", mods = "CMD", action = act.ScrollByPage(1) },
		{ key = "Home", mods = "CMD", action = act.ScrollToTop },
		{ key = "End", mods = "CMD", action = act.ScrollToBottom },

		-- line editing
		{ key = "Backspace", mods = "CMD", action = act.SendKey({ key = "u", mods = "CTRL" }) },
		{ key = "LeftArrow", mods = "CMD", action = act.SendKey({ key = "a", mods = "CTRL" }) },
		{ key = "RightArrow", mods = "CMD", action = act.SendKey({ key = "e", mods = "CTRL" }) },
		{ key = "LeftArrow", mods = "ALT", action = act.SendKey({ key = "b", mods = "ALT" }) },
		{ key = "RightArrow", mods = "ALT", action = act.SendKey({ key = "f", mods = "ALT" }) },
		{ key = "a", mods = "LEADER|CTRL", action = act.SendKey({ key = "a", mods = "CTRL" }) },

		-- font size
		{ key = "=", mods = "CMD", action = act.IncreaseFontSize },
		{ key = "-", mods = "CMD", action = act.DecreaseFontSize },
		{ key = "0", mods = "CMD", action = act.ResetFontSize },

		-- app
		{ key = "p", mods = "CMD|SHIFT", action = act.ActivateCommandPalette },
		{ key = "r", mods = "CMD", action = act.ReloadConfiguration },
		{ key = "d", mods = "LEADER", action = act.ShowDebugOverlay },
		{ key = "h", mods = "CMD", action = act.HideApplication },
		{ key = "m", mods = "CMD", action = act.Hide },
		{ key = "q", mods = "CMD", action = act.QuitApplication },
	}

	for i = 1, 9 do
		table.insert(config.keys, {
			key = tostring(i),
			mods = "CMD",
			action = act.ActivateTab(i == 9 and -1 or i - 1),
		})
	end

	for i = 1, 8 do
		table.insert(config.keys, {
			key = tostring(i),
			mods = "CTRL|CMD",
			action = act.MoveTab(i - 1),
		})
	end

	-- CTRL+hjkl move / META+hjkl resize, aware of Neovim (needs backend-wezterm in nvim)
	local smart_splits = wezterm.plugin.require("https://github.com/smart-splits-nvim/backend-wezterm")
	smart_splits.apply_to_config(config)

	-- CTRL+SHIFT+hjkl resize too, since Rift takes ALT+hjkl first. In nvim this
	-- sends ALT+hjkl, which smart-splits maps; Rift doesn't see sent keys.
	for key, dir in pairs({ h = "Left", j = "Down", k = "Up", l = "Right" }) do
		table.insert(config.keys, {
			key = key,
			mods = "CTRL|SHIFT",
			action = wezterm.action_callback(function(win, pane)
				if pane:get_user_vars().IS_NVIM == "true" then
					win:perform_action(act.SendKey({ key = key, mods = "META" }), pane)
				else
					win:perform_action(act.AdjustPaneSize({ dir, 3 }), pane)
				end
			end),
		})
	end

	return config
end

return M
