# dotfiles

My config for macOS (daily driver), an Arch desktop, and the Ubuntu boxes I develop on over SSH.

![Neovim](images/nvim-screenshot.png)

## macOS

- **Window manager:** [rift](https://github.com/acsandmann/rift), with tiling and 5 virtual workspaces on Alt+1…5
- **Bar:** [SketchyBar](https://github.com/FelixKratz/SketchyBar), configured in Lua
- **Terminal:** [Rex](https://www.superlogical.com/rex), with sessions that also run on the Ubuntu box. WezTerm (nightly) runs the floating scratchpad for notes on ⌥N
- **Keyboard:** Karabiner. Caps Lock is Control when held and Escape when tapped; Right Option is Hyper
- **Launcher:** Raycast (settings in `macos/config.rayconfig`)
- **Secrets:** Bitwarden app, plus the `rbw` CLI for loading environment variables

```bash
git clone git@github.com:schester44/dotfiles.git ~/.dotfiles
~/.dotfiles/install/mac.sh
```

The script installs the Homebrew packages in `macos/Brewfile`, links the configs, installs Node through nvm, installs fonts, applies macOS defaults (Dock, Finder, key repeat), and starts SketchyBar and rift. It prints the remaining manual steps when it finishes. Rex isn't installed by the script; get it from the Rex website.

## Arch (desktop)

Hyprland, ironbar, Walker, WezTerm, and keyd for Mac-style modifier keys. Details and key bindings are in [arch/README.md](arch/README.md).

```bash
git clone https://github.com/schester44/dotfiles.git ~/.dotfiles
~/.dotfiles/install/arch.sh
```

## Ubuntu (remote boxes)

For an existing Ubuntu machine you develop on over SSH. Pick the parts you want; each one installs what it needs, and running it again is safe.

```bash
git clone https://github.com/schester44/dotfiles.git ~/.dotfiles
~/.dotfiles/install/ubuntu.sh nvim pi claude   # or: all
~/.dotfiles/install/ubuntu.sh                  # list the parts
```

Parts: `base` (ripgrep, fd, fzf, bat, eza, zoxide), `zsh` (plugins, starship, `.zshrc`, login shell), `git` (`.gitconfig`, delta), `node` (nvm + LTS), `nvim` (latest release, plugins, config), `lazygit`, `pi`, `claude`, `rex` (Rex, btop and yazi configs).

## Links

`install/links` lists every link from `~` into this repo, and which machines get it. The install scripts link through `install/link.sh`.

```bash
install/link.sh            # link everything for this OS
install/link.sh --check    # list missing, wrong or broken links, change nothing
```

A real file where a link should go is moved to `<name>.bak-<timestamp>` first.

pi's `~/.pi/agent/settings.json` isn't a link, because pi writes to it. `install/pi-settings.sh` merges the shared settings from `install/pi-settings.json` into each machine's own file.

## Shared

- **Neovim:** `home/.config/nvim`
- **Zsh:** `home/.zshrc` loads every `home/.config/zsh/*.zsh`, one file per topic (`git.zsh`, `files.zsh`, `wt.zsh` for git worktrees, ...)
- **Git:** `home/.gitconfig` (delta pager). Machine-specific settings go in `~/.gitconfig.local`
- **Rex:** `home/.config/rex` (key bindings, and actions for worktrees, PR review, forking agent sessions and a lazygit float)
- **Other configs:** starship, lazygit, btop, yazi, pi agent (`home/.pi/agent`)
- **Colors:** `colors/theme.json` links to the active palette (`grapelean.json` or `cobalt44.json`). nvim and WezTerm read it; SketchyBar reads `grapelean.json`

Local, uncommitted files: `~/.env` (secrets), `~/.zshrc.local`, `~/.gitconfig.local`.

## Layout

```
home/      linked into ~ (see install/links)
arch/      hyprland, ironbar, walker, keyd, sddm, package lists, sc
macos/     rift, sketchybar, karabiner, raycast, scratchpad, Brewfile, defaults, fonts, wallpaper
install/   mac.sh, arch.sh, ubuntu.sh, link.sh and its list, pi settings, global npm packages
colors/    color palettes
bin/       scripts on PATH (tunnel, kport)
```
