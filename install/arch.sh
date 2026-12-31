#!/usr/bin/env bash
# Sets up an Arch desktop: packages, links, Hyprland session, keyd, services.
# Run as your normal user; it asks for sudo when needed. Safe to run again.

set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run this without sudo." >&2; exit 1; }
[[ -f /etc/arch-release ]] || { echo "This script is for Arch Linux." >&2; exit 1; }

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="$DOTFILES/arch"

say() { printf '\033[1;35m==>\033[0m \033[1m%s\033[0m\n' "$*"; }

say "pacman packages"
sudo pacman -S --needed - <"$ARCH/packages/pacman.txt"

say "AUR packages"
if ! command -v yay >/dev/null; then
  build="$(mktemp -d)"
  git clone https://aur.archlinux.org/yay.git "$build/yay"
  (cd "$build/yay" && makepkg -si --noconfirm)
  rm -rf "$build"
fi
yay -S --needed - <"$ARCH/packages/aur.txt"

say "links"
"$DOTFILES/install/link.sh"
"$DOTFILES/install/pi-settings.sh"

say "pi"
if ! command -v pi >/dev/null && [[ ! -x "$HOME/.local/bin/pi" ]]; then
  # with ~/.local/bin on PATH, the installer links pi there
  mkdir -p "$HOME/.local/bin"
  curl -fsSL https://pi.dev/install.sh | PATH="$HOME/.local/bin:$PATH" sh
fi

say "Claude Code"
if ! command -v claude >/dev/null && [[ ! -x "$HOME/.local/bin/claude" ]]; then
  curl -fsSL https://claude.ai/install.sh | bash
fi

say "GitHub credentials"
# In ~/.gitconfig.local, because ~/.gitconfig is shared with the other machines
for host in github.com gist.github.com; do
  key="credential.https://$host.helper"
  git config --file "$HOME/.gitconfig.local" --replace-all "$key" ""
  git config --file "$HOME/.gitconfig.local" --add "$key" "!/usr/bin/gh auth git-credential"
done
gh auth status >/dev/null 2>&1 || gh auth login

say "fonts"
mkdir -p "$HOME/.local/share/fonts"
unzip -qo "$DOTFILES/macos/fonts.zip" -d "$HOME/.local/share/fonts"
# App glyphs in the bar's workspaces; same version as mac.sh
curl -fsSL -o "$HOME/.local/share/fonts/sketchybar-app-font.ttf" \
  "https://github.com/kvndrsslr/sketchybar-app-font/releases/download/v2.0.28/sketchybar-app-font.ttf"
fc-cache -f

say "login shell"
zsh_path="$(command -v zsh)"
[[ "$(getent passwd "$USER" | cut -d: -f7)" == "$zsh_path" ]] || chsh -s "$zsh_path"

say "desktop session"
"$ARCH/setup/session.sh"
"$ARCH/setup/keyd.sh"
sudo systemctl enable --now bluetooth

say "PostgreSQL"
"$ARCH/setup/postgres.sh"

say "done"
echo "Optional: arch/setup/ufw.sh sets up the firewall."
echo "Optional: arch/setup/sunshine.sh sets up Sunshine for streaming to Moonlight."
echo "Optional: arch/setup/crimson.sh sets up the local LLM server (RX 7900 XTX)."
