# Arch desktop

Hyprland on Arch. Neovim, zsh, git, WezTerm, btop, yazi and the colors are shared with the other machines and live in `home/` and `colors/`; everything here is Arch only.

```bash
git clone https://github.com/schester44/dotfiles.git ~/.dotfiles
~/.dotfiles/install/arch.sh
```

## Layout

```
hypr/       Hyprland (Lua config) and hyprpaper
uwsm/       session environment
quickshell/ top bar and its panels
vicinae/    launcher
llama-swap/ local LLM models
systemd/    user services for quickshell and llama-swap (copied, not linked)
keyd/       macOS-style modifier keys (copied to /etc/keyd)
sddm/       login screen theme (copied to /usr/share/sddm)
sunshine/   Sunshine streaming config (README inside)
packages/   pacman and AUR package lists
setup/      session, keyd, postgres, ufw, sunshine, llm, syncthing
```

## Packages

- `pacadd <pkg>`: install
- `pacrm <pkg>`: remove, with dependencies nothing else needs
- `pacfzf`: pick packages from a fuzzy list

## Per-machine settings

Copy the examples; the copies aren't tracked.

- `hypr/conf/local.lua`: monitors and scaling (`local.lua.example`)
- `uwsm/env.local`: cursor size and toolkit scaling
- `home/.config/wezterm/local.lua`: font size (`local.lua.example`)

## Hyprland keybindings

Modifiers are remapped by keyd: left Alt = Cmd, Win = Option, right Alt = Hyper,
Caps = Ctrl when held / Escape when tapped. Keep the keyboard in Windows mode.

| Keybind | Action |
|---------|--------|
| `Cmd + letter` | Sent to the app as Ctrl + letter (WezTerm gets the real Cmd) |
| `Cmd + Q` | Close window |
| `Cmd + Space` | App launcher |
| `Cmd + Shift + Space` | My commands |
| `Cmd + Tab` | Next window |
| `Option + H/J/K/L` | Move focus |
| `Option + Shift + H/J/K/L` | Move window |
| `Option + 1-0` | Switch workspace |
| `Option + Shift + 1-0` | Move window to workspace |
| `Option + Tab` | Next workspace |
| `Option + Return` | Fullscreen |
| `Option + F` | Toggle floating |
| `Option + O` or `/` | Flip split direction |
| `Option + Ctrl + =` | Even out splits |
| `Option + Ctrl + O` | Choose the workspace's layout |
| `Option + Ctrl + H/J/K/L` | Join window into a stack with its neighbour |
| `Option + ,` | Stack or unstack windows |
| `Option + Ctrl + 0` | Take window out of its stack |
| `Option + P/N` | Previous / next window in stack |
| `Option + S` | Scratchpad |
| `Hyper + T/B/O/P/M` | Terminal / browser / Obsidian / Bitwarden / Spotify |
| `Hyper + Space` | Clipboard history |
| `Hyper + E` | Emoji picker |
| `Hyper + F` | Files |
| `Hyper + N` | Notifications |
| `Hyper + K` | Search all keybindings |
| `Hyper + Shift + P` | Color picker |
| `Cmd + Shift + O` | Copy text from the screen (OCR) |
| `Hyper + 1-9` | Open a top bar item, counted from the left |
| `Hyper + Shift + A/U/W/T` | Audio / Bluetooth / network panel, btop |

## Top bar

A Quickshell config in `arch/quickshell/` ([README](quickshell/README.md)). Click an item to open its panel.

- **Sound**: scroll to change the volume, middle-click to mute
- **Control Center**: one icon that opens these three
  - **Network**: Ethernet status and Wi-Fi
  - **Bluetooth**: connect, disconnect and pair devices. With more than one adapter, it shows which one each device uses; click an adapter to pair new devices with it, or switch it off
  - **Night light**: warmth; middle-click its button to switch. Schedule in `hypr/hyprsunset.conf`
- **Local models**: click one to load it, pause and resume, free the GPU; middle-click to pause. Models are in `llama-swap/config.yaml`, set up by `setup/llm.sh`
- **Notifications**: history and Do Not Disturb (middle-click)
- **Clock**: calendar
- **Tray icons**: left-click opens the app, right-click its menu

## Idle

The screen turns off after 30 minutes without input (`hypr/hypridle.conf`). The machine never sleeps or locks by itself.
