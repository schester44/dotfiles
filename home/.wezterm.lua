local wezterm = require("wezterm")

local theme = require("theme")
local window = require("window")
local keymaps = require("keymaps")

local config = wezterm.config_builder()

keymaps.apply(config)
theme.apply(config)
window.apply(config)

config.enable_wayland = true -- Linux only
config.enable_kitty_keyboard = true
config.audible_bell = "SystemBeep"

-- Per-machine overrides (not tracked in git, see local.lua.example)
local ok, local_config = pcall(require, "local")
if ok and type(local_config) == "table" and local_config.apply then
	local_config.apply(config)
end

return config
