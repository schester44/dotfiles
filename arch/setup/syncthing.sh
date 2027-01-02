#!/usr/bin/env bash
# Syncthing, for the Obsidian vault (~/Documents/vaults/primary). Safe to re-run.
# Run as your normal user; it asks for sudo when needed.
set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run this without sudo."; exit 1; }
LAN="192.168.1.0/24"
VAULT="$HOME/Documents/vaults/primary"

echo "==> Installing Syncthing"
sudo pacman -S --needed syncthing

echo "==> Firewall: sync and discovery from the LAN (the web UI stays on localhost)"
sudo ufw allow in proto tcp from "$LAN" to any port 22000 comment syncthing >/dev/null
sudo ufw allow in proto udp from "$LAN" to any port 22000 comment syncthing >/dev/null
sudo ufw allow in proto udp from "$LAN" to any port 21027 comment syncthing >/dev/null

echo "==> Preparing $VAULT"
mkdir -p "$VAULT"
# .stignore is never synced, so each machine needs its own. The shared rules live in
# .stglobalignore, which arrives with the vault (Syncthing shows an error until it does).
if [[ ! -e "$VAULT/.stignore" ]]; then
  echo '#include .stglobalignore' >"$VAULT/.stignore"
fi

echo "==> Starting Syncthing"
systemctl --user enable --now syncthing.service

for _ in {1..20}; do
  if ID="$(syncthing cli show system 2>/dev/null | jq -er .myID)"; then
    echo
    echo "Syncthing is running: http://localhost:8384"
    echo "This machine's device ID:"
    echo "  $ID"
    exit 0
  fi
  sleep 1
done
echo "Syncthing isn't answering yet. Check: journalctl --user -u syncthing -n 50"
exit 1
