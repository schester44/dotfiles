# dotfiles

My config for macOS (daily driver) and the Ubuntu boxes I develop on over SSH.

![Neovim](images/nvim-screenshot.png)

## macOS

- **Window manager:** [rift](https://github.com/acsandmann/rift), with tiling and 5 virtual workspaces on Alt+1…5
- **Bar:** [SketchyBar](https://github.com/FelixKratz/SketchyBar), configured in Lua
- **Terminal:** [Rex](https://www.superlogical.com/rex), with sessions that also run on the Ubuntu box. WezTerm (nightly) runs the floating scratchpad for notes on ⌥N
- **Keyboard:** Karabiner. Caps Lock is Control when held and Escape when tapped; Right Option is Hyper
- **Launcher:** Raycast (settings in `platform/macos/config.rayconfig`)
- **Secrets:** Bitwarden app, plus the `rbw` CLI for loading environment variables

```bash
git clone git@github.com:schester44/dotfiles.git ~/.dotfiles
~/.dotfiles/install-mac.sh
```

The script installs Homebrew packages, symlinks configs, installs Node through nvm, installs fonts, applies macOS defaults (Dock, Finder, key repeat), and starts SketchyBar and rift. It prints the remaining manual steps when it finishes. Rex isn't installed by the script; get it from the Rex website.

## Ubuntu (remote boxes)

For an existing Ubuntu machine you develop on over SSH. Pick the parts you want; each one installs what it needs, and running it again is safe. Files it would replace are kept as `<name>.bak-<timestamp>`.

```bash
git clone https://github.com/schester44/dotfiles.git ~/.dotfiles
~/.dotfiles/install-ubuntu.sh nvim pi claude   # or: all
~/.dotfiles/install-ubuntu.sh                  # list the parts
```

Parts: `base` (ripgrep, fd, fzf, bat, eza, zoxide), `zsh` (plugins, starship, `.zshrc`, login shell), `git` (`.gitconfig`, delta), `node` (nvm + LTS), `nvim` (latest release + config), `lazygit`, `pi`, `claude`.

## Shared

- **Neovim:** `home/.config/nvim`
- **Zsh:** `home/.zshrc`, `home/.config/zsh` (aliases, functions, `wt` for git worktrees)
- **Git:** `home/.gitconfig` (delta pager). Machine-specific settings go in `~/.gitconfig.local`
- **Rex:** `home/.config/rex` (key bindings, and actions for worktrees, PR review, forking agent sessions and a lazygit float)
- **Other configs:** starship, lazygit, btop, yazi, pi agent (`home/.pi/agent`)
- **Colors:** `system/theme.json` links to the active palette in `system/colors/`. nvim and WezTerm read it; SketchyBar reads `grapelean.json`

Local, uncommitted files: `~/.env` (secrets), `~/.zshrc.local`, `~/.gitconfig.local`.

## Layout

```
home/            symlinked into ~
platform/macos/  rift, sketchybar, karabiner, raycast, scratchpad, brew.sh, defaults
bin/             scripts on PATH (tunnel, kport, dropdb-force)
system/          color palettes, fonts, global npm packages
scripts/         vault-sync
```
