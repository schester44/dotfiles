#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Keybindings
# @vicinae.icon ⌨️
# @vicinae.mode silent
# @vicinae.keywords ["shortcuts", "hotkeys", "keys", "help"]
#
# Every Hyprland bind that has a description, searchable by action or key.
set -euo pipefail

hyprctl binds -j | jq -r '
  # Modifier names as in arch/README.md
  def mods:
    [ if . % 128 >= 64 and . % 16 >= 12 then "Hyper" else
        (if . % 128 >= 64 then "Cmd" else empty end),
        (if . % 16 >= 8 then "Option" else empty end),
        (if . % 8 >= 4 then "Ctrl" else empty end)
      end,
      (if . % 2 == 1 then "Shift" else empty end) ];
  def key:
    { "20": "-", "21": "=" }[.keycode | tostring]
    // ({ period: ".", comma: ",", slash: "/", tab: "Tab", RETURN: "Return", SPACE: "Space" }[.key])
    // .key;
  .[]
  | select(.has_description)
  # One row for the ten workspace keys
  | select(.description | test("orkspace ([2-9]|10)$") | not)
  | if .description | test("orkspace 1$") then .description |= sub("1$"; "1-10") | .key = "1-0" else . end
  | "\(.description)   \u2014   \((.modmask | mods) + [key] | join(" + "))"
' | vicinae dmenu -n "Keybindings" -p "Search shortcuts..." --no-section >/dev/null || true
