# Bar and panels

A Quickshell config: the top bar, plus sound, Bluetooth, network and calendar panels.
The bar copies sketchybar's `float` style; colors come from `colors/theme.json`.
Saving a file reloads it.

- `Bar.qml`: the bar. `PanelHost.qml`: the card the panels share.
- `*Panel.qml`: one per panel. `Audio.qml`, `Bt.qml`, `Net.qml`: the data behind them.
- `Theme.qml`: colors, sizes and fonts.

```bash
qs ipc call panel toggle sound             # or bluetooth, network, calendar
systemctl --user restart quickshell
journalctl --user -u quickshell -f         # logs
```
