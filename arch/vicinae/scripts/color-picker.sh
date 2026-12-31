#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Color Picker
# @vicinae.icon 🎨
# @vicinae.mode silent
# @vicinae.keywords ["colour", "hex", "eyedropper", "hyprpicker"]
#
# Click a pixel; its hex color goes to the clipboard.
set -uo pipefail

pkill -x hyprpicker && exit 0 # pressing it again cancels
sleep 0.2                     # let the launcher close first

color=$(hyprpicker -f hex 2>/dev/null | grep -oE '#[0-9A-Fa-f]{6}' | head -n1)
[[ -n "$color" ]] || exit 0
printf '%s' "$color" | wl-copy >/dev/null 2>&1

# A swatch as the notification's image
swatch="$XDG_RUNTIME_DIR/picked-${color#\#}.svg"
echo "<svg xmlns='http://www.w3.org/2000/svg' width='72' height='72'><rect width='72' height='72' fill='$color'/></svg>" >"$swatch"
notify-send -e -a "Color Picker" -i "$swatch" "$color" "Copied to the clipboard"
