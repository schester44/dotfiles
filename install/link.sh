#!/usr/bin/env bash
# Links the dotfiles into ~, as listed in install/links.
#
#   install/link.sh                 link everything for this OS
#   install/link.sh zsh nvim        Linux: link only these groups (install/ubuntu.sh does this)
#   install/link.sh --check         list what's missing or points somewhere else, change nothing
#
# A real file or directory where a link should go is moved to <name>.bak-<timestamp>.
# Safe to run again.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LIST="$DOTFILES/install/links"
STAMP="$(date +%Y%m%d-%H%M%S)"

check=false
groups=()
for arg in "$@"; do
  case "$arg" in
  --check) check=true ;;
  *) groups+=("$arg") ;;
  esac
done

case "$(uname -s)" in
Darwin) os=mac ;;
*) os=linux ;;
esac

# Arch gets the linux lines plus its own
arch=false
[[ -f /etc/arch-release ]] && arch=true

# whether a line's group applies on this run: mac, linux and arch lines only on
# that OS; every other line on the Mac always, and on Linux unless groups are
# named that leave it out
wanted() {
  local group="$1"
  case "$group" in
  mac | linux) [[ "$group" == "$os" ]] && return 0 || return 1 ;;
  arch) $arch && return 0 || return 1 ;;
  esac
  [[ "$os" == mac || ${#groups[@]} -eq 0 ]] && return 0
  local g
  for g in "${groups[@]}"; do [[ "$g" == "$group" ]] && return 0; done
  return 1
}

problems=0

# link_one <absolute source> <absolute destination>
link_one() {
  local src="$1" dest="$2"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    return
  fi
  if $check; then
    if [[ -L "$dest" ]]; then
      echo "wrong   ${dest/#$HOME/~} -> $(readlink "$dest")"
    elif [[ -e "$dest" ]]; then
      echo "file    ${dest/#$HOME/~} (a real file, not a link)"
    else
      echo "missing ${dest/#$HOME/~}"
    fi
    problems=$((problems + 1))
    return
  fi
  mkdir -p "$(dirname "$dest")"
  if [[ -e "$dest" && ! -L "$dest" ]]; then
    mv "$dest" "$dest.bak-$STAMP"
    echo "    backed up ${dest/#$HOME/~} -> ${dest/#$HOME/~}.bak-$STAMP"
  fi
  ln -sfn "$src" "$dest"
  echo "    linked ${dest/#$HOME/~}"
}

while read -r group src dest; do
  [[ -z "$group" || "$group" == \#* ]] && continue
  wanted "$group" || continue
  if [[ "$src" == */\* ]]; then
    for item in "$DOTFILES/${src%/\*}"/*; do
      [[ -e "$item" ]] && link_one "$item" "$HOME/$dest/$(basename "$item")"
    done
  else
    link_one "$DOTFILES/$src" "$HOME/$dest"
  fi
done <"$LIST"

# links into the repo that point at nothing (a file that moved or was deleted)
for dir in "$HOME" "$HOME/.config" "$HOME/.pi/agent" "$HOME/.claude/skills"; do
  [[ -d "$dir" ]] || continue
  for path in "$dir"/* "$dir"/.[!.]*; do
    if [[ -L "$path" && ! -e "$path" && "$(readlink "$path")" == "$DOTFILES"/* ]]; then
      if $check; then
        echo "broken  ${path/#$HOME/~} -> $(readlink "$path")"
        problems=$((problems + 1))
      else
        rm "$path"
        echo "    removed broken link ${path/#$HOME/~}"
      fi
    fi
  done
done

if $check; then
  if [[ $problems -eq 0 ]]; then
    echo "all links in place"
  else
    exit 1
  fi
fi
