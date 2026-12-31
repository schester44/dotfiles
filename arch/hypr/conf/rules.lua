-- https://wiki.hypr.land/configuring/core/rules/

hl.window_rule({
    -- Ignore maximize requests from all apps
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- TUI floating windows
hl.window_rule({
    name   = "tui-float",
    match  = { class = "tui-float" },
    float  = true,
    size   = { 1200, 800 },
    center = true,
})

-- Btop floating window (wider)
hl.window_rule({
    name   = "btop-float",
    match  = { class = "btop-float" },
    float  = true,
    size   = { 1800, 900 },
    center = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

-- Where apps open. Picture-in-picture floats on every workspace instead.
hl.window_rule({
    name      = "wezterm-workspace",
    match     = { class = "org.wezfurlong.wezterm" },
    workspace = "1",
})

hl.window_rule({
    name      = "firefox-workspace",
    match     = { class = "firefox", title = "negative:Picture-in-Picture" },
    workspace = "2",
})

hl.window_rule({
    name  = "firefox-pip",
    match = { class = "firefox", title = "Picture-in-Picture" },
    float = true,
    pin   = true,
})
