#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Open Dotfiles
# @vicinae.icon 📂
# @vicinae.mode silent
# @vicinae.keywords ["config", "nvim"]
uwsm-app -- wezterm start --cwd "$HOME/.dotfiles" -- nvim >/dev/null 2>&1 &
