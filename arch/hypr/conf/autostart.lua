-- Background apps (quickshell, hyprpaper, hyprsunset, vicinae, cliphist, polkit agent)
-- are systemd user services, enabled in arch/setup/session.sh.
-- Environment variables live in ~/.config/uwsm/env (per-machine: env.local),
-- Hyprland-only ones in ~/.config/uwsm/env-hyprland.
local programs = require("conf.programs")

hl.on("hyprland.start", function()
    hl.exec_cmd("uwsm-app -- " .. programs.terminal)
end)
