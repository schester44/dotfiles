-- Menus
hl.bind("SUPER + SPACE",         hl.dsp.exec_cmd("vicinae toggle"), { description = "Launcher" })
hl.bind("SUPER + SHIFT + SPACE", hl.dsp.exec_cmd("vicinae 'vicinae://launch/scripts?toggle=true'"), { description = "My commands" })

-- Sunshine: turn the real monitor back on if a stream left it off
hl.bind("SUPER + CTRL + ALT + M", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.dotfiles/arch/sunshine/display.sh stop"), { description = "Restore monitor after streaming" })
