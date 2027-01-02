#!/usr/bin/env bash
# SDDM login screen + UWSM-managed Hyprland session. Safe to re-run.
# Run as your normal user; it asks for sudo when needed.
set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run this without sudo."; exit 1; }
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
UNITS="$HOME/.config/systemd/user"
UWSM_SRC="$DOTFILES/arch/uwsm"
UWSM_DST="$HOME/.config/uwsm"

# Check this first: without the link the session would start with no environment.
if [[ -e "$UWSM_DST" || -L "$UWSM_DST" ]] && [[ "$(readlink -f "$UWSM_DST")" != "$(readlink -f "$UWSM_SRC")" ]]; then
  echo "$UWSM_DST already exists and is not a link to $UWSM_SRC."
  echo "Move it away and re-run."
  exit 1
fi

echo "==> Installing packages"
sudo pacman -S --needed uwsm sddm qt6-svg inter-font

echo "==> Installing login theme"
sudo install -d /usr/share/sddm/themes/dotfiles /etc/sddm.conf.d
sudo cp -r "$DOTFILES/arch/sddm/dotfiles/." /usr/share/sddm/themes/dotfiles/
sudo chown -R root:root /usr/share/sddm/themes/dotfiles
sudo chmod -R u=rwX,go=rX /usr/share/sddm/themes/dotfiles
sudo tee /etc/sddm.conf.d/10-dotfiles.conf >/dev/null <<'CONF'
[General]
InputMethod=

[Theme]
Current=dotfiles
CONF

echo "==> Backing up current config"
BACKUP="$HOME/.local/state/session-backup/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP" "$UNITS"
cp -r "$UNITS" "$BACKUP/systemd-user"

echo "==> Switching to systemd-managed session"
[[ -e "$UWSM_DST" ]] || ln -s "$UWSM_SRC" "$UWSM_DST"
cp "$DOTFILES/arch/systemd/user/quickshell.service" "$UNITS/"
systemctl --user daemon-reload
systemctl --user enable vicinae quickshell hyprpaper hyprsunset hypridle cliphist hyprpolkitagent
# Older setups used ironbar, walker and elephant
rm -f "$UNITS/graphical-session.target.wants/"{ironbar,walker,elephant}.service "$UNITS/"{walker,elephant}.service

echo "==> Enabling login screen"
sudo systemctl enable sddm.service

echo
echo "Done. Backup: $BACKUP"
echo "Save your work, then run: reboot"
