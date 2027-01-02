local browser = require("conf.programs").browser

-- Hyper = right Alt. keyd turns it into Ctrl+Alt+Super, which no app uses.
local HYPER = "CTRL + ALT + SUPER + "

local function app(keys, cmd, desc)
    hl.bind(HYPER .. keys, hl.dsp.exec_cmd("uwsm-app -- " .. cmd), { description = desc })
end
-- Focus the app's window, switching to its workspace; start the app if it has no window
local function raise(keys, class, cmd, desc)
    hl.bind(HYPER .. keys, function()
        for _, window in ipairs(hl.get_windows()) do
            if window.class == class then
                hl.dispatch(hl.dsp.focus({ window = window }))
                return
            end
        end
        hl.exec_cmd("uwsm-app -- " .. cmd)
    end, { description = desc })
end

app("T",         "wezterm start",                "Terminal")
app("B",         browser,                        "Browser")
app("SHIFT + B", browser .. " --private-window", "Private browser")
app("F",         "nautilus --new-window",        "Files")
app("O",         "obsidian",                     "Notes")
raise("P",       "Bitwarden", "bitwarden-desktop", "Password manager")
app("M",         "spotify-launcher",             "Spotify")

-- Controls
local function tui(keys, class, cmd, desc)
    app(keys, "wezterm start --class " .. class .. " -- " .. cmd, desc)
end
local function panel(keys, name, desc)
    hl.bind(HYPER .. keys, hl.dsp.exec_cmd("qs ipc call panel toggle " .. name), { description = desc })
end
panel("SHIFT + A", "sound",     "Audio control")
panel("SHIFT + U", "bluetooth", "Bluetooth control")
panel("SHIFT + W", "network",   "Network control")
panel("N",         "notifications", "Notifications")
-- By position in the top bar, from the left
for i = 1, 9 do
    hl.bind(HYPER .. i, hl.dsp.exec_cmd("qs ipc call panel nth " .. i), { description = "Top bar item " .. i })
end
tui("SHIFT + T", "btop-float", "btop",              "Activity")

-- Commands from arch/vicinae/scripts, also in the launcher
local function script(keys, name, desc)
    hl.bind(HYPER .. keys, hl.dsp.exec_cmd("bash $HOME/.local/share/vicinae/scripts/" .. name .. ".sh"), { description = desc })
end
script("K",         "keybindings",  "Keybindings")
script("SHIFT + P", "color-picker", "Color picker")

hl.bind(HYPER .. "E", hl.dsp.exec_cmd("vicinae 'vicinae://launch/core/search-emojis?toggle=true'"), { description = "Emoji picker" })
hl.bind(HYPER .. "SPACE", hl.dsp.exec_cmd("vicinae 'vicinae://launch/clipboard/history?toggle=true'"), { description = "Clipboard history" })
