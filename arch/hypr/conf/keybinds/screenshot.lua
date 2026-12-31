-- Screenshots with Omasnap. SUPER is the left Alt key via keyd.
-- Captures are copied to the clipboard and saved in ~/Pictures/Screenshots.
hl.bind("SUPER + SHIFT + 1", hl.dsp.exec_cmd("omasnap region"), { description = "Screenshot region" })
hl.bind("SUPER + SHIFT + 2", hl.dsp.exec_cmd("omasnap fullscreen"), { description = "Screenshot monitor" })
hl.bind("SUPER + SHIFT + 3", hl.dsp.exec_cmd("omasnap windows"), { description = "Screenshot window" })
hl.bind("SUPER + SHIFT + 4", hl.dsp.exec_cmd("omasnap smart --editor overlay"), { description = "Screenshot and annotate" })
hl.bind("SUPER + SHIFT + O", hl.dsp.exec_cmd("bash $HOME/.local/share/vicinae/scripts/capture-text.sh"), { description = "Copy text from screen (OCR)" })

-- Show the capture overlay instantly
hl.layer_rule({ match = { namespace = "^omasnap$" }, no_anim = true, animation = "none" })
