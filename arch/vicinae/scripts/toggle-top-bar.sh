#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Toggle Top Bar
# @vicinae.icon 🖥️
# @vicinae.mode silent
# @vicinae.keywords ["quickshell", "hide", "show"]
if systemctl --user is-active -q quickshell; then
  systemctl --user stop quickshell
else
  systemctl --user start quickshell
fi
