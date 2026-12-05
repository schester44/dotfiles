#!/usr/bin/env bash
# Merges install/pi-settings.json into ~/.pi/agent/settings.json.
#
# pi writes to its settings file (device ID, changelog versions, the model you
# last picked), so each machine keeps its own real file instead of a link into
# the repo. The shared settings in install/pi-settings.json win; keys only the
# machine has, such as defaultModel, are kept. `packages` is combined, so a
# package installed on only one machine stays there. Safe to run again.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHARED="$DOTFILES/install/pi-settings.json"
TARGET="$HOME/.pi/agent/settings.json"

mkdir -p "$(dirname "$TARGET")"

# an old link into the repo: start from what it pointed at, if anything
if [[ -L "$TARGET" ]]; then
  current="$(cat "$TARGET" 2>/dev/null || echo '{}')"
  rm "$TARGET"
  printf '%s\n' "$current" >"$TARGET"
fi
[[ -s "$TARGET" ]] || echo '{}' >"$TARGET"

tmp="$(mktemp)"
jq -s '
  (.[0] * .[1])
  + { packages: ((.[0].packages // []) + (.[1].packages // [])
      | reduce .[] as $p ([]; if index([$p]) then . else . + [$p] end)) }
' "$TARGET" "$SHARED" >"$tmp"
mv "$tmp" "$TARGET"
echo "    merged pi settings into ${TARGET/#$HOME/~}"
