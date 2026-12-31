hl.config({
    input = {
        kb_layout = "us",
        -- Caps/Alt/Win remapping is done by keyd (arch/keyd/default.conf)

        repeat_delay = 200,
        repeat_rate  = 35,

        follow_mouse = 1,
        sensitivity  = 0, -- -1.0 - 1.0, 0 means no modification

        touchpad = { natural_scroll = false },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Example per-device config
hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })
