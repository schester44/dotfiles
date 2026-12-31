# Bar and panels

A Quickshell config: the top bar, plus sound, Bluetooth, network, night light,
notification and calendar panels. It also shows notifications and tray icons.
The bar copies sketchybar's `float` style; colors come from `colors/theme.json`.
Saving a file reloads it.

- `Bar.qml`: the bar. `PanelHost.qml`: the card the panels share.
- `*Panel.qml`: one per panel. `Audio.qml`, `Bt.qml`, `Net.qml`, `Night.qml`, `Notifs.qml`: the data behind them.
- `Theme.qml`: colors, sizes and fonts.

```bash
qs ipc call panel toggle sound             # or bluetooth, network, night, notifications, calendar
qs ipc call toggle dnd                     # or night
systemctl --user restart quickshell
journalctl --user -u quickshell -f         # logs
```
