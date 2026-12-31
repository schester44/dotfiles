#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Choose Layout
# @vicinae.icon 🪟
# @vicinae.mode silent
# @vicinae.keywords ["tiling", "bsp", "scrolling", "master", "stack", "workspace"]
#
# Sets the current workspace's layout, until Hyprland's config reloads.
set -euo pipefail

names=(BSP Scrolling "Master stack" "One at a time")
layouts=(dwindle scrolling master monocle)

read -r id current < <(hyprctl activeworkspace -j | jq -r '"\(.id) \(.tiledLayout // "")"')

pick=$(for i in "${!names[@]}"; do
  [[ "${layouts[i]}" == "$current" ]] && echo "${names[i]}  ✓" || echo "${names[i]}"
done | vicinae dmenu -n "Layout" -p "Layout for workspace $id..." --no-section -f index) || exit 0

[[ "$pick" =~ ^[0-3]$ ]] || exit 0
hyprctl eval "hl.workspace_rule({ workspace = \"$id\", layout = \"${layouts[pick]}\" })" >/dev/null
