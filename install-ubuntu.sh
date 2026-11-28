#!/usr/bin/env bash
# Pick-what-you-want setup for an existing Ubuntu box (remote development).
#
#   ./install-ubuntu.sh nvim pi claude     # just these (plus what they need)
#   ./install-ubuntu.sh all                # everything below
#   ./install-ubuntu.sh                    # list the parts
#
# Safe to re-run. Files it would replace are moved to <name>.bak-<timestamp>.

# Parts are called by name ("part_$p" in need), which shellcheck can't follow,
# so it thinks they and the helpers they use are never called.
# shellcheck disable=SC2329

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DOTFILES
HOME_SRC="$DOTFILES/home"
CONF_SRC="$HOME_SRC/.config"
BIN="$HOME/.local/bin"
STAMP="$(date +%Y%m%d-%H%M%S)"

PARTS=(base zsh git node nvim tmux lazygit pi claude)
declare -A DESC=(
  [base]="ripgrep, fd, fzf, bat, eza, zoxide, jq, build tools"
  [zsh]="zsh + plugins, starship, .zshrc, login shell"
  [git]=".gitconfig, delta"
  [node]="nvm + Node LTS"
  [nvim]="latest Neovim release, tree-sitter CLI, config"
  [tmux]="tmux + config"
  [lazygit]="lazygit + config"
  [pi]="pi coding agent + ~/.pi/agent"
  [claude]="Claude Code"
)

say() { printf '\033[1;35m==>\033[0m \033[1m%s\033[0m\n' "$*"; }

usage() {
  echo "usage: $(basename "$0") <part>... | all"
  echo
  for p in "${PARTS[@]}"; do printf '  %-8s %s\n' "$p" "${DESC[$p]}"; done
}

# link <source> <dest>: symlink, backing up whatever real file was there
link() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [[ -e "$dest" && ! -L "$dest" ]]; then
    mv "$dest" "$dest.bak-$STAMP"
    echo "    backed up $dest → $dest.bak-$STAMP"
  fi
  ln -sfn "$src" "$dest"
}

APT_UPDATED=
apt_install() {
  if [[ -z "$APT_UPDATED" ]]; then
    sudo apt-get update -qq
    APT_UPDATED=1
  fi
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@" >/dev/null
}

arch() {
  case "$(uname -m)" in
    x86_64) echo x86_64 ;;
    aarch64 | arm64) echo arm64 ;;
    *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
  esac
}

# Each part runs once, after the parts it needs.
declare -A RAN=()
need() {
  local p
  for p in "$@"; do
    [[ -n "${RAN[$p]:-}" ]] && continue
    RAN[$p]=1
    "part_$p"
  done
}

load_node() {
  export NVM_DIR="$HOME/.nvm"
  # shellcheck disable=SC1091
  source "$NVM_DIR/nvm.sh"
}

# -----------------------------------------------------------

part_base() {
  say "base packages"
  apt_install build-essential curl git unzip jq ripgrep fd-find fzf bat eza zoxide python3-venv
  mkdir -p "$BIN"
  # Ubuntu renames these two
  command -v fdfind >/dev/null && ln -sfn "$(command -v fdfind)" "$BIN/fd"
  command -v batcat >/dev/null && ln -sfn "$(command -v batcat)" "$BIN/bat"
}

part_zsh() {
  need base
  say "zsh"
  apt_install zsh zsh-autosuggestions zsh-syntax-highlighting
  if ! command -v starship >/dev/null && [[ ! -x "$BIN/starship" ]]; then
    curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b "$BIN" >/dev/null
  fi
  link "$HOME_SRC/.zshrc" "$HOME/.zshrc"
  link "$CONF_SRC/zsh" "$HOME/.config/zsh"
  link "$CONF_SRC/starship.toml" "$HOME/.config/starship.toml"
  local zsh_path
  zsh_path="$(command -v zsh)"
  if [[ "$(getent passwd "$USER" | cut -d: -f7)" != "$zsh_path" ]]; then
    sudo chsh -s "$zsh_path" "$USER"
    echo "    login shell is now zsh (takes effect on next login)"
  fi
}

part_git() {
  say "git"
  apt_install git git-delta
  link "$HOME_SRC/.gitconfig" "$HOME/.gitconfig"
}

part_node() {
  need base
  say "node"
  if [[ ! -s "$HOME/.nvm/nvm.sh" ]]; then
    # PROFILE=/dev/null: .zshrc already knows where nvm lives
    curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | PROFILE=/dev/null bash >/dev/null
  fi
  load_node
  nvm install --lts >/dev/null
  nvm alias default 'lts/*' >/dev/null
  echo "    node $(node --version)"
}

part_nvim() {
  need base node
  say "neovim"
  local tarball dir
  tarball="nvim-linux-$(arch).tar.gz"
  dir="/opt/nvim-linux-$(arch)"
  local latest current
  latest="$(curl -fsSL https://api.github.com/repos/neovim/neovim/releases/latest | jq -r .tag_name)"
  current="$("$dir/bin/nvim" --version 2>/dev/null | head -1 | awk '{print $2}' || true)"
  if [[ "$current" != "$latest" ]]; then
    curl -fsSLo "/tmp/$tarball" "https://github.com/neovim/neovim/releases/download/$latest/$tarball"
    sudo rm -rf "$dir"
    sudo tar -C /opt -xzf "/tmp/$tarball"
    rm -f "/tmp/$tarball"
  fi
  sudo ln -sfn "$dir/bin/nvim" /usr/local/bin/nvim
  echo "    $(nvim --version | head -1)"
  # rest.nvim installs its rocks with luarocks
  apt_install luarocks
  # nvim-treesitter (main branch) compiles parsers with the tree-sitter CLI
  load_node
  command -v tree-sitter >/dev/null || npm install -g --silent tree-sitter-cli
  link "$CONF_SRC/nvim" "$HOME/.config/nvim"
  echo "    installing plugins…"
  { nvim --headless '+Lazy! restore' +qa && nvim --headless '+Lazy! build rest.nvim' +qa; } >/dev/null 2>&1 ||
    echo "    (plugin install had errors; open nvim and run :Lazy)"
}

part_tmux() {
  say "tmux"
  apt_install tmux
  link "$CONF_SRC/tmux" "$HOME/.config/tmux"
}

part_lazygit() {
  say "lazygit"
  apt_install lazygit
  link "$CONF_SRC/lazygit" "$HOME/.config/lazygit"
}

part_pi() {
  need node
  say "pi"
  load_node
  xargs npm install -g --silent <"$DOTFILES/system/packages/npm.txt"
  local item
  for item in "$HOME_SRC/.pi/agent"/*; do
    link "$item" "$HOME/.pi/agent/$(basename "$item")"
  done
}

part_claude() {
  need base
  say "claude code"
  if ! command -v claude >/dev/null && [[ ! -x "$BIN/claude" ]]; then
    curl -fsSL https://claude.ai/install.sh | bash
  fi
}

# -----------------------------------------------------------

if [[ $# -eq 0 ]]; then
  usage
  exit 0
fi

if ! grep -q '^ID=ubuntu' /etc/os-release 2>/dev/null; then
  echo "This script is for Ubuntu (use install.sh on Arch, install-mac.sh on macOS)." >&2
  exit 1
fi

want=()
for arg in "$@"; do
  if [[ "$arg" == all ]]; then
    want=("${PARTS[@]}")
    break
  fi
  if [[ -z "${DESC[$arg]:-}" ]]; then
    echo "unknown part: $arg" >&2
    echo >&2
    usage >&2
    exit 1
  fi
  want+=("$arg")
done

sudo -n true 2>/dev/null || sudo -v
need "${want[@]}"

say "done"
[[ -n "${RAN[zsh]:-}" ]] && echo "Start a new shell (or run 'exec zsh')."
exit 0
