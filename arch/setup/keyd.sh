#!/usr/bin/env bash
# macOS-style modifier keys via keyd. Safe to re-run.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$DOTFILES/arch/keyd/default.conf"

keyd check "$SRC"
sudo install -d /etc/keyd
# Replace any old symlink with a real, root-owned copy
sudo rm -f /etc/keyd/default.conf
sudo install -m 644 "$SRC" /etc/keyd/default.conf
sudo systemctl enable keyd
sudo systemctl restart keyd
systemctl is-active keyd
