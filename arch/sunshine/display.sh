#!/usr/bin/env bash
# Sunshine prep command for the "Desktop" app: stream a virtual monitor sized to
# the Moonlight client, so the Mac gets a full screen with no black bars.
#
#   display.sh start   create a headless output at the client's resolution and
#                      turn the real monitors off, so every workspace moves to it
#   display.sh stop    remove it and reload Hyprland, which turns the real
#                      monitors back on
#
# Sunshine passes SUNSHINE_CLIENT_WIDTH/HEIGHT/FPS. If the screen at the desk
# stays black after streaming, press Super+Ctrl+Alt+M or run `display.sh stop`.
set -euo pipefail

NAME=MOONLIGHT

start() {
  local width="${SUNSHINE_CLIENT_WIDTH:-1920}"
  local height="${SUNSHINE_CLIENT_HEIGHT:-1080}"
  local fps="${SUNSHINE_CLIENT_FPS:-60}"
  # Retina-sized streams get 1.6x, close to macOS's default "looks like" size
  # (2880x1864 -> 1800x1165). 2x made the bar and terminal too big.
  local scale="${MOONLIGHT_SCALE:-1}"
  (( height > 1600 )) && scale="${MOONLIGHT_SCALE:-1.6}"

  if ! hyprctl monitors all -j | jq -e --arg n "$NAME" 'any(.[]; .name == $n)' >/dev/null; then
    hyprctl output create headless "$NAME" >/dev/null
    sleep 0.5
  fi
  hyprctl eval "hl.monitor({ output = \"$NAME\", mode = \"${width}x${height}@${fps}\", position = \"0x0\", scale = $scale })" >/dev/null

  # Turn off every other monitor; Sunshine then captures the only one left
  local mon
  for mon in $(hyprctl monitors -j | jq -r --arg n "$NAME" '.[] | select(.name != $n) | .name'); do
    hyprctl eval "hl.monitor({ output = \"$mon\", disabled = true })" >/dev/null
  done
  sleep 0.5
}

stop() {
  hyprctl output remove "$NAME" >/dev/null 2>&1 || true
  hyprctl reload >/dev/null
  # Start the idle countdown again, so the real monitor doesn't stay on
  systemctl --user try-restart hypridle || true
}

case "${1:-}" in
  start) start ;;
  stop) stop ;;
  *) echo "usage: $0 start|stop" >&2; exit 1 ;;
esac
