#!/usr/bin/env bash
# Local LLM server: Crimson with Qwen4-35B-A3B, for a 24 GB RX 7900 XTX. Safe to re-run.
# Serves http://<this machine>:8080/v1 to the LAN, without a password.
# Run as your normal user; it asks for sudo when needed.
set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run this without sudo."; exit 1; }
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAN="192.168.1.0/24"
PORT=8080

VERSION=v0.5.0
TARBALL="crimson-$VERSION-linux-x86_64-xtx-poll.tar.gz"
TARBALL_SHA=4162cf1afc884f42a227cbfd7b3e9bee96266cd8f2b9755c0b08e77600a84d00
APP="$HOME/.local/opt/crimson"

MODELS="$HOME/.local/share/amd-engine"
MODEL_URL="https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/3260a77d6f04ad2a5b227b1915b6a1d148140fad/UD-IQ4_XS"
MODEL_SHAS="9ac1d6d207656af457571f7acd06896f0af1a71c40cd14ea1c99d2c1d2bd1832  Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf
419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4  Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf"

echo "==> Crimson $VERSION"
if [[ ! -x "$APP/$VERSION/crimson-server" ]]; then
  mkdir -p "$APP/dl" "$APP/$VERSION"
  curl -fL -o "$APP/dl/$TARBALL" "https://github.com/Maggus407/Crimson/releases/download/$VERSION/$TARBALL"
  echo "$TARBALL_SHA  $APP/dl/$TARBALL" | sha256sum -c -
  tar --no-same-owner -xzf "$APP/dl/$TARBALL" -C "$APP/$VERSION"
fi
ln -sfn "$VERSION" "$APP/current"

echo "==> Model (32 GB), then a checksum"
mkdir -p "$MODELS"
while read -r _ file; do
  [[ -f "$MODELS/$file" ]] || { curl -fL --retry 10 -C - -o "$MODELS/$file.part" "$MODEL_URL/$file" && mv "$MODELS/$file.part" "$MODELS/$file"; }
done <<<"$MODEL_SHAS"
(cd "$MODELS" && sha256sum -c - <<<"$MODEL_SHAS")

echo "==> Service"
mkdir -p "$HOME/.config/systemd/user"
cp "$DOTFILES/arch/systemd/user/crimson.service" "$HOME/.config/systemd/user/"
systemctl --user daemon-reload
systemctl --user enable --now crimson.service

echo "==> Start at boot, without logging in"
sudo loginctl enable-linger "$USER"

echo "==> Firewall: port $PORT from the LAN only"
sudo ufw allow in proto tcp from "$LAN" to any port "$PORT" comment crimson

echo
echo "Done: http://$(ip -4 route get 1.1.1.1 | grep -oP 'src \K\S+'):$PORT/v1, model qwen4"
