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

## Apps

`apps.json` (linked into `~/.config/sunshine/`) has two entries:

- **Desktop**: `display.sh start` creates a virtual monitor at the Mac's
  resolution and turns the real monitor off, so every workspace moves to it
  and the Mac gets a full screen with no black bars. Ending the session runs
  `display.sh stop`, which turns the real monitor back on. Streams taller than
  1600 px get 1.6x scaling (Retina); set `MOONLIGHT_SCALE` to override.
- **Mirror Monitor**: streams the real 3440x1440 monitor as-is (black bars).

Sunshine only runs the stop command when the session is *quit*, not when
Moonlight disconnects. If the monitor at the desk is black, press
`Super+Ctrl+Alt+M` (left Alt is Super) or run `arch/sunshine/display.sh stop`.

## Moonlight settings on the Mac

- **Resolution**: Native, so the virtual monitor matches the Mac's screen.
- **Quit app on host PC after ending stream**: on, so the real monitor comes
  back on when you end the stream.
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

On the Mac, rift also uses Option shortcuts and would take them before
Moonlight sees them. Cmd+Shift+M, while Moonlight is the front app, switches
Option shortcuts between the stream (the default) and the Mac. A tag next to
the layout indicator in sketchybar shows which: `⌥ STREAM` in blue or `⌥ MAC`
in gray. To send them to the stream, sketchybar
(`macos/sketchybar/items/moonlight_keys.lua`) switches rift to its `moonlight`
binding mode, which has no shortcuts except Cmd+Shift+M. The choice is kept
when you leave Moonlight. Karabiner's Option+A/S/C panel shortcuts always stay
on the Mac.

If Option stops working in a stream while the tag says `⌥ STREAM`, run
`rift-cli query binding-mode` with Moonlight in front: it should say
`moonlight`.

## Troubleshooting

- Logs: `journalctl --user -u sunshine -f`
- A Hyprland "share" picker appearing at login means `capture = wlr` is not
  being read. Check `~/.config/sunshine/sunshine.conf` is the symlink.
- Someone must be logged into Hyprland; Sunshine can't stream the SDDM login
  screen. A locked screen streams fine and can be unlocked from the Mac.
