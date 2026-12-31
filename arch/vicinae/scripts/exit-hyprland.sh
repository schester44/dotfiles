#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Exit Hyprland
# @vicinae.mode silent
# @vicinae.keywords ["log out", "logout", "quit"]
if command -v hyprshutdown >/dev/null 2>&1; then
  hyprshutdown
elif uwsm check is-active; then
  uwsm stop
else
  hyprctl dispatch 'hl.dsp.exit()'
fi
