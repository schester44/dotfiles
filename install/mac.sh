#!/usr/bin/env bash

set -euo pipefail

export DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$DOTFILES/bin:$PATH"

MAC="$DOTFILES/macos"

# -----------------------------------------------------------
# Homebrew + gum (install early for pretty output)
# -----------------------------------------------------------
if ! command -v brew &>/dev/null; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
# Fresh installs don't put brew on PATH for this shell
eval "$(/opt/homebrew/bin/brew shellenv)"
brew install gum 2>/dev/null

# -----------------------------------------------------------
# Homebrew packages
# -----------------------------------------------------------
# Not wrapped in gum spin: some casks prompt for a sudo password
gum style --bold "🍺 Installing Homebrew packages"
brew analytics off
brew bundle --file "$MAC/Brewfile"

# -----------------------------------------------------------
# Symlinks (install/links lists them)
# -----------------------------------------------------------
gum style --bold "🔗 Linking dotfiles"
"$DOTFILES/install/link.sh"
"$DOTFILES/install/pi-settings.sh"

# -----------------------------------------------------------
# GitHub authentication
# -----------------------------------------------------------
if ! gh auth status &>/dev/null; then
  gum style --bold "🔐 Authenticating with GitHub"
  gh auth login
else
  gum style --bold "🔐 GitHub already authenticated"
fi

# -----------------------------------------------------------
# Node (via nvm)
# -----------------------------------------------------------
gum spin --spinner dot --title "Installing Node via nvm..." -- bash -c '
  export NVM_DIR="$HOME/.nvm"
  [ -s "$(brew --prefix nvm)/nvm.sh" ] && source "$(brew --prefix nvm)/nvm.sh"
  nvm install --lts
'

# -----------------------------------------------------------
# pi
# -----------------------------------------------------------
# Not wrapped in gum spin: the installer asks questions
if ! command -v pi &>/dev/null && [[ ! -x "$HOME/.local/bin/pi" ]]; then
  gum style --bold "🤖 Installing pi"
  mkdir -p "$HOME/.local/bin"
  # needs nvm's node; with ~/.local/bin on PATH, the installer links pi there
  bash -c '
    export NVM_DIR="$HOME/.nvm"
    source "$(brew --prefix nvm)/nvm.sh"
    export PATH="$HOME/.local/bin:$PATH"
    curl -fsSL https://pi.dev/install.sh | sh
  '
fi

# -----------------------------------------------------------
# Fonts
# -----------------------------------------------------------
gum spin --spinner dot --title "Installing fonts..." -- bash -c '
  FONT_DIR="$HOME/Library/Fonts"
  mkdir -p "$FONT_DIR"
  unzip -o "'"$DOTFILES"'/macos/fonts.zip" -d "$FONT_DIR"
  curl -fsSL -o "$FONT_DIR/sketchybar-app-font.ttf" \
    "https://github.com/kvndrsslr/sketchybar-app-font/releases/download/v3.0.61/sketchybar-app-font.ttf"
'

# -----------------------------------------------------------
# macOS defaults (Finder, Dock, inputs, wallpaper, etc.)
# -----------------------------------------------------------
gum style --bold "🍎 Applying macOS defaults"
"$MAC/setup.sh"

# -----------------------------------------------------------
# Dottt (manual DMG install)
# -----------------------------------------------------------
gum spin --spinner dot --title "Installing Dottt..." -- bash -c '
  DOTTT_DMG="/tmp/dottt.dmg"
  curl -fsSL -o "$DOTTT_DMG" "https://github.com/dottt-app/dottt-releases/releases/download/v0.12.0/dottt-app-0.12.0.dmg"
  hdiutil attach "$DOTTT_DMG" -nobrowse -quiet
  cp -R "/Volumes/dottt-app-0.12.0/Dottt.app" /Applications/ 2>/dev/null || cp -R /Volumes/dottt-app*/Dottt.app /Applications/
  hdiutil detach "/Volumes/dottt-app-0.12.0" -quiet 2>/dev/null || true
  rm -f "$DOTTT_DMG"
'

# -----------------------------------------------------------
# SketchyBar Toggle fork (cancellable hide delay)
# -----------------------------------------------------------
bash "$MAC/sketchybar/install-toggle.sh"

# -----------------------------------------------------------
# Services (sketchybar, rift)
# -----------------------------------------------------------
gum style --bold "🚀 Starting services"
brew services start sketchybar
rift service install
rift service start

# -----------------------------------------------------------
# Karabiner
# -----------------------------------------------------------
# macOS doesn't let scripts grant Input Monitoring / Accessibility, so launch
# Karabiner (it requests permissions on first run) and open the settings panes.
# Its background services start themselves at login once approved.
gum style --bold "⌨️  Setting up Karabiner"
open -a "Karabiner-Elements"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

# -----------------------------------------------------------
# Done
# -----------------------------------------------------------
gum style \
  --border double \
  --border-foreground 212 \
  --padding "1 2" \
  --margin "1 0" \
  --bold \
  "✅ Dotfiles installed successfully!" \
  "" \
  "Manual steps:" \
  "" \
  "  1. Grant permissions (the settings panes are already open)" \
  "     Accessibility: rift, Raycast, sketchybar" \
  "     Input Monitoring: karabiner_grabber, Karabiner-Core-Service" \
  "     Karabiner also asks to approve its driver extension:" \
  "     System Settings → General → Login Items & Extensions → Driver Extensions" \
  "" \
  "  2. Import Raycast settings" \
  "     macos/config.rayconfig" \
  "" \
  "  3. Sign into apps" \
  "     1Password, Raycast, Spotify, Firefox, Obsidian" \
  "     App Store: install HazeOver (Purchased)" \
  "" \
  "  4. Secrets: rbw config set email/base_url, rbw login, create ~/.env" \
  "" \
  "  5. Restart your terminal (or run 'exec zsh')"
