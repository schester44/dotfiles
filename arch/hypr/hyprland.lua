-- https://wiki.hypr.land/configuring/
require("conf.monitors")
require("conf.autostart")
require("conf.appearance")
require("conf.input")
require("conf.keybinds")
require("conf.rules")
require("conf.apps")

-- Per-machine overrides (not tracked in git, may be absent)
local ok, err = pcall(require, "conf.local")
if not ok and not tostring(err):find("module 'conf.local' not found", 1, true) then
    error(err)
end
