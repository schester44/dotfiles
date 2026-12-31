local browser = require("conf.programs").browser

-- Hyper = right Alt. keyd turns it into Ctrl+Alt+Super, which no app uses.
local HYPER = "CTRL + ALT + SUPER + "

local function app(keys, cmd, desc)
    hl.bind(HYPER .. keys, hl.dsp.exec_cmd("uwsm app -- " .. cmd), { description = desc })
end
app("T",         "wezterm start",                "Terminal")
app("B",         browser,                        "Browser")
app("SHIFT + B", browser .. " --private-window", "Private browser")
app("O",         "obsidian",                     "Notes")
app("P",         "bitwarden-desktop",            "Password manager")
app("M",         "spotify-launcher",             "Spotify")

-- Controls
local function tui(keys, class, cmd, desc)
    app(keys, "wezterm start --class " .. class .. " -- " .. cmd, desc)
end
tui("SHIFT + A", "tui-float",  "wiremix -v output", "Audio control")
tui("SHIFT + U", "tui-float",  "bluetui",           "Bluetooth control")
tui("SHIFT + W", "tui-float",  "impala",            "Wifi control")
tui("SHIFT + T", "btop-float", "btop",              "Activity")

hl.bind(HYPER .. "SPACE", hl.dsp.exec_cmd("walker -m clipboard"), { description = "Clipboard history" })
