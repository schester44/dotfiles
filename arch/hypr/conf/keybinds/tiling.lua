-- Option = windows and workspaces. (Cmd belongs to apps, see mac.lua;
-- Hyper launches things, see apps.lua.) ALT is the Win key via keyd.

local directions = { H = "left", L = "right", K = "up", J = "down" }

hl.bind("ALT + SHIFT + O", hl.dsp.layout("togglesplit"), { description = "Toggle split" })
hl.bind("ALT + SHIFT + F", hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating" })
hl.bind("ALT + RETURN",    hl.dsp.window.fullscreen(), { description = "Fullscreen" })

for key, dir in pairs(directions) do
    hl.bind("ALT + " .. key,         hl.dsp.focus({ direction = dir }), { description = "Focus window: " .. dir })
    hl.bind("ALT + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }), { description = "Move window: " .. dir })
    hl.bind("SUPER + ALT + " .. key, hl.dsp.window.move({ into_group = dir }),
        { description = "Move window to group: " .. dir })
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

-- Groups
hl.bind("ALT + period",         hl.dsp.group.toggle(), { description = "Toggle window grouping" })
hl.bind("SUPER + ALT + period", hl.dsp.window.move({ out_of_group = true }), { description = "Move active window out of group" })
hl.bind("SUPER + ALT + P",      hl.dsp.group.prev(), { description = "Previous window in group" })
hl.bind("SUPER + ALT + N",      hl.dsp.group.next(), { description = "Next window in group" })
