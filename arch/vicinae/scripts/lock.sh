#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Lock
# @vicinae.icon 🔒
# @vicinae.mode silent
# @vicinae.keywords ["screen", "session"]
if ! command -v hyprlock >/dev/null; then
  echo "hyprlock isn't installed"
  exit 1
fi
pidof -q hyprlock || uwsm-app -- hyprlock >/dev/null 2>&1 &
