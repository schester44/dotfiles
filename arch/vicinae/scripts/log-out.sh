#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Log Out
# @vicinae.icon 🚪
# @vicinae.mode silent
# @vicinae.keywords ["logout", "exit", "quit", "end session", "hyprland"]
if command -v hyprshutdown >/dev/null 2>&1; then
  hyprshutdown
elif uwsm check is-active; then
  uwsm stop
else
  hyprctl dispatch 'hl.dsp.exit()'
fi
