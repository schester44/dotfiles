#!/usr/bin/env bash
# Local LLM server for a 24 GB RX 7900 XTX. Safe to re-run.
# llama-swap serves http://<this machine>:8080/v1 to the LAN, without a password,
# and loads one model at a time: qwen4 (on Crimson) or glimmer (on Citri).
# Run as your normal user; it asks for sudo when needed.
set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run this without sudo."; exit 1; }
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAN="192.168.1.0/24"
PORT=8080
OPT="$HOME/.local/opt"
UNITS="$HOME/.config/systemd/user"

# release <app> <version> <url> <sha256>: unpack into ~/.local/opt/<app>/<version>
release() {
  local app="$OPT/$1" version="$2" url="$3" sha="$4"
  local file="$app/dl/${url##*/}"
  echo "==> $1 $version"
  if [[ ! -d "$app/$version" ]]; then
    mkdir -p "$app/dl"
    curl -fL -o "$file" "$url"
    echo "$sha  $file" | sha256sum -c -
    mkdir "$app/$version"
    tar --no-same-owner -xzf "$file" -C "$app/$version"
  fi
  ln -sfn "$version" "$app/current"
}

# model <dir> <url> <"sha  file" lines>: download what's missing, then check it
model() {
  local dir="$1" url="$2" shas="$3" file
  mkdir -p "$dir"
  while read -r _ file; do
    [[ -f "$dir/$file" ]] || { curl -fL --retry 10 -C - -o "$dir/$file.part" "$url/$file" && mv "$dir/$file.part" "$dir/$file"; }
  done <<<"$shas"
  (cd "$dir" && sha256sum -c - <<<"$shas")
}

echo "==> Packages"
sudo pacman -S --needed ruby vulkan-headers vulkan-icd-loader shaderc cmake git base-devel

release llama-swap v287 \
  https://github.com/mostlygeek/llama-swap/releases/download/v287/llama-swap_287_linux_amd64.tar.gz \
  925c5e968328aecf528eaf6a418e928119f6e821b709b328f953d1896dc325ac
release crimson v0.5.0 \
  https://github.com/Maggus407/Crimson/releases/download/v0.5.0/crimson-v0.5.0-linux-x86_64-xtx-poll.tar.gz \
  4162cf1afc884f42a227cbfd7b3e9bee96266cd8f2b9755c0b08e77600a84d00

echo "==> Citri (builds from source)"
export GEM_HOME="$OPT/citri" GEM_PATH="$OPT/citri" PATH="$OPT/citri/bin:$PATH"
# base64 and erb: Arch's ruby package leaves them out
gem install --conservative --no-user-install --no-document \
  base64 erb citri:0.2.5 citri-museglimmer15-rx7900xtx:0.5.7

echo "==> Qwen4 35B (32 GB)"
model "$HOME/.local/share/amd-engine" \
  https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/3260a77d6f04ad2a5b227b1915b6a1d148140fad/UD-IQ4_XS \
  "9ac1d6d207656af457571f7acd06896f0af1a71c40cd14ea1c99d2c1d2bd1832  Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf
419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4  Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf"
# Image input. Crimson crashes on the F16 file: it reads only BF16 and F32.
model "$HOME/.local/share/amd-engine" \
  https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/3260a77d6f04ad2a5b227b1915b6a1d148140fad \
  "db3ccef727493272bd338ca87a3e186caaf5fe442118de1c561f7e07ac15a70e  mmproj-BF16.gguf"

echo "==> Muse Glimmer 30B (19 GB)"
model "$HOME/.local/share/muse-glimmer" \
  https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B-GGUF/resolve/916bf4e6737f6e99751310a7d4c569f21da516aa \
  "ded20b3bb3e98b9872a53e6e4c59b4b2e4c77d793c9559ac5c534d415addeb91  Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf
f60ab6dee1087d830cea161e8b9aa0190fe4e1dd857a78caa892aa2664f461d2  dflash-Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf
7b7ccaf0d05732d42c6c41add16616086cffdf426c7c55b9460db82429da2827  mmproj-Muse-Glimmer-1.5-30B-INT4.gguf"

echo "==> Service"
mkdir -p "$UNITS"
# Older setups ran Crimson directly
systemctl --user disable --now crimson.service 2>/dev/null || true
rm -f "$UNITS/crimson.service"
cp "$DOTFILES/arch/systemd/user/llama-swap.service" "$UNITS/"
systemctl --user daemon-reload
systemctl --user enable --now llama-swap.service

echo "==> Start at boot, without logging in"
sudo loginctl enable-linger "$USER"

echo "==> Firewall: port $PORT from the LAN only"
sudo ufw allow in proto tcp from "$LAN" to any port "$PORT" comment llm

echo
echo "Done: http://$(ip -4 route get 1.1.1.1 | grep -oP 'src \K\S+'):$PORT/v1, models qwen4 and glimmer"
