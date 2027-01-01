# Bar and panels

A Quickshell config: the top bar, plus sound, Bluetooth, network, night light,
local models, notification and calendar panels. It also shows notifications and tray icons.
The bar copies sketchybar's `float` style; colors come from `colors/theme.json`.
Saving a file reloads it.

- `Bar.qml`: the bar. `PanelHost.qml`: the card the panels share.
- `ControlPanel.qml`: buttons for network, Bluetooth and night light, which share one bar item (`inside` in `Ui.qml`).
- `*Panel.qml`: one per panel. `Audio.qml`, `Bt.qml`, `Net.qml`, `Night.qml`, `Llm.qml`, `Notifs.qml`: the data behind them.
- `AppIcons.qml`: the app glyphs in the workspaces. Names come from `macos/sketchybar/config/icons.lua`; `aliases` maps window classes that don't match.
- `Theme.qml`: colors, sizes and fonts.

```bash
qs ipc call panel toggle sound             # or control, bluetooth, network, night, llm, notifications, calendar
qs ipc call panel nth 1                    # by position in the bar
qs ipc call toggle dnd                     # or night, llm (pause/resume)
systemctl --user restart quickshell
journalctl --user -u quickshell -f         # logs
```
