-- https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    -- Render XWayland apps at native resolution instead of blurry-upscaling
    -- them at fractional scales
    xwayland = { force_zero_scaling = true },

    general = {
        gaps_in  = 5,
        gaps_out = { top = 10, right = 20, bottom = 20, left = 20 },

        border_size = 1,

        col = {
            active_border   = "rgba(ffffff59)",
            inactive_border = "rgba(ffffff14)",
        },

        resize_on_border = false,
        allow_tearing    = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Dimming, not the border, shows which window is active
        dim_inactive = true,
        dim_strength = 0.25,

        shadow = {
            enabled      = true,
            range          = 30,
            render_power   = 3,
            offset         = { 0, 8 },
            color          = "rgba(00000080)",
            color_inactive = "rgba(00000033)",
        },

        blur = {
            enabled  = true,
            size     = 4,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    -- Stacked windows: a thin line per window above the stack
    group = {
        col = { border_active = "rgba(ffffff59)", border_inactive = "rgba(ffffff14)" },
        groupbar = {
            render_titles    = false,
            gradients        = false,
            height           = 6,
            indicator_height = 4,
            rounding         = 2,
            col = { active = "rgba(ffffffcc)", inactive = "rgba(ffffff33)" },
        },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },
    master  = { new_status = "master" },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,

        -- Wake the screen on input even if hypridle isn't running
        key_press_enables_dpms  = true,
        mouse_move_enables_dpms = true,
    },

    -- Disable the "Support Hyprland" donation popup
    ecosystem = { no_donation_nag = true },
})

-- https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 } } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 } } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 } } })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 2,    bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.2,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = false, speed = 0.5,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = false, speed = 0.5,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })
