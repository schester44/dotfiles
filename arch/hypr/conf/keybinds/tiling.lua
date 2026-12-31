-- Option = windows and workspaces. (Cmd belongs to apps, see mac.lua;
-- Hyper launches things, see apps.lua.) ALT is the Win key via keyd.

local directions = { H = "left", L = "right", K = "up", J = "down" }

-- Same keys as rift on macOS (macos/rift/config.toml)
hl.bind("ALT + F",     hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating" })
hl.bind("ALT + O",     hl.dsp.layout("togglesplit"), { description = "Flip split direction" })
hl.bind("ALT + slash", hl.dsp.layout("togglesplit"), { description = "Flip split direction" })
hl.bind("ALT + CTRL + O", hl.dsp.exec_cmd("bash $HOME/.local/share/vicinae/scripts/layout.sh"), { description = "Choose workspace layout" })

-- Run fn, which moves focus around, without the pointer jumping along
local function keep_pointer(fn)
    local before = hl.get_config("cursor.no_warps")
    hl.config({ cursor = { no_warps = true } })
    fn()
    hl.config({ cursor = { no_warps = before } })
end

-- Focus wraps around at the screen edge, so check b really is on that side of a
local function is_beside(a, b, dir)
    if dir == "left"  then return b.at.x < a.at.x end
    if dir == "right" then return b.at.x > a.at.x end
    if dir == "up"    then return b.at.y < a.at.y end
    return b.at.y > a.at.y
end

-- Put the focused window in one stack with its neighbour
local function join(dir)
    local window = hl.get_active_window()
    if not window or window.floating then return end
    keep_pointer(function()
        hl.dispatch(hl.dsp.focus({ direction = dir }))
        local neighbour = hl.get_active_window()
        local found = neighbour and neighbour.address ~= window.address and not neighbour.floating
            and neighbour.workspace.id == window.workspace.id and is_beside(window, neighbour, dir)
        if found and not neighbour.group then hl.dispatch(hl.dsp.group.toggle()) end
        hl.dispatch(hl.dsp.focus({ window = window }))
        if found then hl.dispatch(hl.dsp.window.move({ into_group = dir })) end
    end)
end

-- Make every split 50/50
local function balance()
    local active = hl.get_active_window()
    if not active then return end
    keep_pointer(function()
        for _, window in ipairs(hl.get_workspace_windows(hl.get_active_workspace())) do
            if not window.floating and not window.hidden then
                hl.dispatch(hl.dsp.focus({ window = window }))
                hl.dispatch(hl.dsp.layout("splitratio 1 exact"))
            end
        end
        hl.dispatch(hl.dsp.focus({ window = active }))
    end)
end
hl.bind("ALT + CTRL + equal", balance, { description = "Even out splits" })
hl.bind("ALT + RETURN",    hl.dsp.window.fullscreen(), { description = "Fullscreen" })

for key, dir in pairs(directions) do
    hl.bind("ALT + " .. key,         hl.dsp.focus({ direction = dir }), { description = "Focus window: " .. dir })
    hl.bind("ALT + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }), { description = "Move window: " .. dir })
    hl.bind("ALT + CTRL + " .. key,  function() join(dir) end, { description = "Join window into a stack: " .. dir })
end

-- Switch to workspace / move active window to workspace (key 0 = workspace 10)
for i = 1, 10 do
    local key = i % 10
    hl.bind("ALT + " .. key,         hl.dsp.focus({ workspace = i }), { description = "Workspace " .. i })
    hl.bind("ALT + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Move window to workspace " .. i })
end

-- Cycle through existing workspaces
hl.bind("ALT + tab",         hl.dsp.focus({ workspace = "e+1" }), { repeating = true, description = "Next workspace" })
hl.bind("ALT + SHIFT + tab", hl.dsp.focus({ workspace = "e-1" }), { repeating = true, description = "Previous workspace" })
hl.bind("ALT + mouse_down",  hl.dsp.focus({ workspace = "e+1" }))
hl.bind("ALT + mouse_up",    hl.dsp.focus({ workspace = "e-1" }))

-- Special workspace (scratchpad)
hl.bind("ALT + S",         hl.dsp.workspace.toggle_special("magic"), { description = "Scratchpad" })
hl.bind("ALT + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }), { description = "Move window to scratchpad" })

-- Move/resize windows by dragging with LMB/RMB
hl.bind("ALT + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind("ALT + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Resize active window (code:20 = minus, code:21 = equals)
local function resize(keys, x, y, desc)
    hl.bind(keys, hl.dsp.window.resize({ x = x, y = y, relative = true }),
        { repeating = true, description = desc })
end
resize("ALT + code:20",         -100, 0,    "Resize narrower")
resize("ALT + code:21",         100,  0,    "Resize wider")
resize("ALT + SHIFT + code:20", 0,    -100, "Resize shorter")
resize("ALT + SHIFT + code:21", 0,    100,  "Resize taller")

-- Stacks (Hyprland calls them groups)
hl.bind("ALT + comma",    hl.dsp.group.toggle(), { description = "Stack or unstack windows" })
hl.bind("ALT + CTRL + 0", hl.dsp.window.move({ out_of_group = true }), { description = "Take window out of stack" })
hl.bind("SUPER + ALT + P",      hl.dsp.group.prev(), { description = "Previous window in stack" })
hl.bind("SUPER + ALT + N",      hl.dsp.group.next(), { description = "Next window in stack" })
