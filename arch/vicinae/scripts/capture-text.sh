#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Copy Text from Screen
# @vicinae.icon 📝
# @vicinae.mode silent
# @vicinae.keywords ["ocr", "extract", "screenshot", "read"]
#
# Select a region; the text in it goes to the clipboard.
set -uo pipefail

pidof -q slurp && exit 0
[[ -t 0 ]] || sleep 0.2 # let the launcher close first

# Freeze the screen while selecting
hyprpicker -r -z >/dev/null 2>&1 &
freeze=$!
trap 'kill "$freeze" 2>/dev/null' EXIT
sleep 0.1

region=$(slurp 2>/dev/null) || exit 0
# Tesseract reads small screen text better enlarged
text=$(grim -s 3 -g "$region" - | tesseract stdin stdout --oem 1 --psm 6 -l "${OCR_LANGS:-eng}" --dpi 300 2>/dev/null)
text=$(sed -e 's/[[:space:]]*$//' <<<"$text")

if [[ -z "$text" ]]; then
  notify-send -e -a "Copy Text" "No text found" "Try selecting a larger area"
  exit 0
fi
printf '%s' "$text" | wl-copy >/dev/null 2>&1
notify-send -e -a "Copy Text" "Text copied" "$(head -c 160 <<<"$text" | sed 's/&/\&amp;/g; s/</\&lt;/g')"
