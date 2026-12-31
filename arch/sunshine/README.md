# Sunshine (stream archbox to the Mac)

Sunshine runs on archbox and streams the Hyprland desktop; Moonlight on the Mac
is the client. Video is encoded on the RX 7900 XT, so it's low latency and
suitable for full desktop use, not just games.

## Install

```bash
~/.dotfiles/arch/setup/sunshine.sh     # from inside the Hyprland session
```

It installs `sunshine` from the AUR, links `sunshine.conf`, enables avahi,
opens the ports to `192.168.1.0/24` (and `tailscale0` if it exists), and starts
the `sunshine` user service, which runs with the graphical session.

Then:

1. Open <https://localhost:47990> on archbox (accept the self-signed cert) and
   create the admin login.
2. On the Mac: `brew install --cask moonlight`. archbox shows up on its own; if
   not, add it by IP (`192.168.1.83`).
3. Click it, and enter the 4-digit PIN in the web UI under **PIN**.
4. Choose **Desktop**.

## Moonlight settings on the Mac

- **Resolution**: archbox's monitor is 3440x1440, so a Mac screen shows it
  with black bars. Pick 3440x1440 (Custom) to keep it sharp.
- **Video codec**: HEVC (or AV1 on an M3 or newer).
- **Capture system keyboard shortcuts**: In fullscreen. Otherwise macOS keeps
  Cmd+Tab, Cmd+Q, Cmd+Space for itself.
- **Optimize mouse for remote desktop** instead of games: on.
- Leave fullscreen or release the keyboard: `Ctrl+Alt+Shift+Q` quits the
  stream, `Ctrl+Alt+Shift+Z` releases the mouse and keyboard.

## Keys

Moonlight sends the Mac's Cmd as Super and Option as Alt, which already matches
the Hyprland binds. keyd must not remap Sunshine's virtual keyboard a second
time, or Cmd and Option come out swapped. If they do, find the device ID with
`sudo keyd monitor` while typing in Moonlight, and exclude it in
`arch/keyd/default.conf`:

```
[ids]
*
-xxxx:yyyy
```

## Troubleshooting

- Logs: `journalctl --user -u sunshine -f`
- A Hyprland "share" picker appearing at login means `capture = wlr` is not
  being read. Check `~/.config/sunshine/sunshine.conf` is the symlink.
- Someone must be logged into Hyprland; Sunshine can't stream the SDDM login
  screen. A locked screen streams fine and can be unlocked from the Mac.
