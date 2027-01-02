-- Cmd = apps. Cmd shortcuts are sent to the focused app as Ctrl shortcuts.
-- WezTerm and Rex Blood have their own Mac-style Cmd (SUPER) shortcuts, so they get
-- the real keys.
-- SUPER is the left Alt key via keyd.

local wezterm = {
    ["org.wezfurlong.wezterm"] = true,
    ["io.github.archcorsair.RexBlood"] = true,
}

local function focused_app()
    -- Vicinae sits on top of the active window and takes the keyboard
    for _, layer in ipairs(hl.get_layers({ namespace = "vicinae-zone" })) do
        if layer.mapped then return "vicinae" end
    end
    local window = hl.get_active_window()
    local class = window and window.class or ""
    return wezterm[class] and "wezterm" or class
end

-- Press and release together so a key can never get stuck down
local function send(mods, key)
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
end

local PASS = { ok = false } -- with auto_consuming: let the app have the real key

-- pick(app) returns mods, key to send, or nil to pass the real key through
local function cmd(keys, pick)
    hl.bind("SUPER + " .. keys, function()
        local mods, key = pick(focused_app())
        if not mods then return PASS end
        send(mods, key)
    end, { repeating = true, auto_consuming = true })
end

-- Cmd + Shift keys used by the desktop itself, so not sent to apps
local RESERVED_SHIFT = { O = true } -- copy text from screen, see screenshot.lua

local function forward(key)
    cmd(key, function(app)
        if app == "wezterm" then return nil end
        return app == "kitty" and "CTRL SHIFT" or "CTRL", key
    end)
    if RESERVED_SHIFT[key] then return end
    cmd("SHIFT + " .. key, function(app)
        if app == "wezterm" then return nil end
        return "CTRL SHIFT", key
    end)
end

-- Not forwarded: Q closes the window; H and M (hide/minimise) have no Ctrl equivalent
for key in ("ABCDEFGIJKLNOPRSTUVWXYZ"):gmatch(".") do forward(key) end
for _, key in ipairs({ "0", "minus", "equal", "comma", "slash", "Return" }) do forward(key) end

-- Cmd + 1-9: tabs. Firefox on Linux uses Alt for these.
for i = 1, 9 do
    cmd(tostring(i), function(app)
        if app == "wezterm" then return nil end
        return app == "firefox" and "ALT" or "CTRL", tostring(i)
    end)
end

-- Cmd + [ ]: back/forward. With Shift: previous/next tab.
for key, tab_mods in pairs({ bracketleft = "CTRL SHIFT", bracketright = "CTRL" }) do
    cmd(key, function(app)
        if app == "wezterm" then return nil end
        return "CTRL", key
    end)
    cmd("SHIFT + " .. key, function(app)
        if app == "wezterm" then return nil end
        return tab_mods, "Tab"
    end)
end

-- Cmd + arrows: start/end of line or document. With Shift: select.
for arrow, target in pairs({
    left = { "", "Home" }, right = { "", "End" },
    up = { "CTRL", "Home" }, down = { "CTRL", "End" },
}) do
    cmd(arrow, function() return target[1], target[2] end)
    cmd("SHIFT + " .. arrow, function() return target[1] .. " SHIFT", target[2] end)
end

-- Cmd + click, e.g. open link in new tab
hl.bind("SUPER + mouse:272", function()
    if focused_app() == "wezterm" then return PASS end
    send("CTRL", "mouse:272")
end, { auto_consuming = true })

-- System shortcuts
hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "Close window" })
hl.bind("SUPER + CTRL + F", hl.dsp.window.fullscreen(), { description = "Fullscreen" })

local function switch_window(keys, forwards)
    hl.bind(keys, function()
        hl.dispatch(hl.dsp.window.cycle_next({ next = forwards }))
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
    end, { repeating = true, description = forwards and "Next window" or "Previous window" })
end
switch_window("SUPER + tab", true)
switch_window("SUPER + SHIFT + tab", false)
