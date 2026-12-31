#!/usr/bin/env bash
# Sunshine stream host, for Moonlight clients (the Mac). Safe to re-run.
# Run as your normal user from inside the Hyprland session; it asks for sudo when needed.
set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run this without sudo."; exit 1; }
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONF_SRC="$DOTFILES/arch/sunshine/sunshine.conf"
CONF_DST="$HOME/.config/sunshine/sunshine.conf"
LAN="192.168.1.0/24"
TCP_PORTS=(47984 47989 47990 48010)
UDP_PORTS=(47998 47999 48000 48002 48010)

echo "==> Installing Sunshine (AUR, builds from source)"
yay -S --needed sunshine

echo "==> Linking config"
mkdir -p "$(dirname "$CONF_DST")"
if [[ -e "$CONF_DST" && ! -L "$CONF_DST" ]]; then
  mv "$CONF_DST" "$CONF_DST.bak"
  echo "  -> Moved existing config to $CONF_DST.bak"
fi
ln -sfn "$CONF_SRC" "$CONF_DST"
APPS_DST="$HOME/.config/sunshine/apps.json"
if [[ -e "$APPS_DST" && ! -L "$APPS_DST" ]]; then
  mv "$APPS_DST" "$APPS_DST.bak"
fi
ln -sfn "$DOTFILES/arch/sunshine/apps.json" "$APPS_DST"

echo "==> Avahi, so Moonlight finds archbox on its own"
sudo systemctl enable --now avahi-daemon

echo "==> Firewall: Sunshine ports from the LAN (and Tailscale, if present)"
for port in "${TCP_PORTS[@]}"; do
  sudo ufw allow in proto tcp from "$LAN" to any port "$port" comment sunshine >/dev/null
done
for port in "${UDP_PORTS[@]}" 5353; do
  sudo ufw allow in proto udp from "$LAN" to any port "$port" comment sunshine >/dev/null
done
if ip link show tailscale0 >/dev/null 2>&1; then
  for port in "${TCP_PORTS[@]}"; do sudo ufw allow in on tailscale0 to any port "$port" proto tcp comment sunshine >/dev/null; done
  for port in "${UDP_PORTS[@]}"; do sudo ufw allow in on tailscale0 to any port "$port" proto udp comment sunshine >/dev/null; done
fi
sudo ufw reload >/dev/null

echo "==> Starting Sunshine with the graphical session"
systemctl --user daemon-reload
# The package names the unit app-dev.lizardbyte.app.Sunshine.service; "sunshine.service"
# is only an Alias=, which exists once the real unit is enabled.
systemctl --user enable --now app-dev.lizardbyte.app.Sunshine.service

sleep 7
if ss -tln | grep -q ':47990 '; then
  echo
  echo "Sunshine is running. Next:"
  echo "  1. Open https://localhost:47990 and create the admin login."
  echo "  2. On the Mac: brew install --cask moonlight, open it, add archbox."
  echo "  3. Enter the PIN Moonlight shows under PIN in the web UI."
else
  echo "Sunshine isn't listening yet. Check: journalctl --user -u sunshine -n 50"
  exit 1
fi
