# Notch panels

Bar chips that drop a panel out of the notch on click or with a keyboard shortcut.
The notch grows down into the panel and shrinks back when it closes.

| Piece | What it does |
| --- | --- |
| `utils/notch_chip.lua` | The chip: a black extension of the notch (a pill on displays without one) |
| `utils/notch_widget.lua` | A chip that opens its panel on click or on hover. Also builds and starts the host |
| `helpers/notch_panel.swift` | The host: one background app that draws every panel. Built to `~/.cache/sketchybar/notch_panel` |
| `panels/<name>.json` | Optional: a command that produces a panel's content |
| `macos/karabiner/karabiner.json` | Keyboard shortcuts: `notch_panel toggle <name>` |

Widgets: `rex_agents` (click or ⌥A; a Claude usage strip at the bottom, and a second page,
`claude_usage`, with the detail: `helpers/claude_usage.py`), `spotify` (hover or ⌥S; a click plays or pauses),
`dottt` (⌥C only: the calendar panel has no chip).

## Add a widget

1. **Chip** (optional: a panel without a chip opens from its shortcut and grows from the notch; see `dottt`). In `items/<name>.lua`:

   ```lua
   local notch_widget = require("utils.notch_widget")
   local chip = notch_widget.new("<name>", { side = "right", icon = { string = "…" } })
   chip:set({ drawing = true })
   ```

   Then `require` it from `items/init.lua`.

   To open the panel on hover, pass `open_on = "hover"`. Pointing at the chip for
   0.2s opens it, so passing over it doesn't. A panel opened this way covers its
   chip, so a click there lands on the panel's top band, which runs the doc's
   top-level `action`. Pass `on_click` too, for clicks that reach the chip itself
   (on displays without a notch). A hover-opened panel leaves keyboard focus where it is.

2. **Content**: choose one way to supply it.
   - **Command** (pulled while the panel is open): `panels/<name>.json`:

     ```json
     { "command": "/usr/bin/python3 -I \"$HOME/.config/sketchybar/helpers/<name>_panel.py\"", "interval": 1 }
     ```

     The command prints a panel doc to stdout. It runs when the panel opens, every
     `interval` seconds while it's open, and right after any action.
   - **File** (pushed by your own watcher): write the doc to
     `~/.cache/sketchybar/panels/<name>.json` whenever the content changes.
     Write it atomically, to a temp file and then rename. The panel re-reads it while it's open.

3. **Shortcut** (optional): copy an Option+A rule in `macos/karabiner/karabiner.json`.
   Keep `shell_command` as `"$HOME/.cache/sketchybar/notch_panel" toggle <name>`.
   macOS 15 and later refuse Option-only hotkeys from apps, so the shortcuts go through Karabiner.

`notch_panel toggle <name>` opens that panel. If another panel is open, it switches to this one.
If this panel is already open, it closes it. `notch_panel show <name> [--hover]` only opens.
`notch_panel hide` closes whatever is open. An open panel closes when you click elsewhere or press Esc.
It also closes shortly after the pointer leaves it, once the pointer has been over it.

## Panel doc

```jsonc
{
  "title": "Agents",          // in the menu bar band, left of the notch
  "subtitle": "2 working",    // right of the notch
  "width": 440,               // points (max 640); the height follows the content (max 800)
  "action": "…",              // optional: runs when you click the top band
  "pages": ["rex_agents", "claude_usage"], // optional: panels to page between, this one
                              // included. A two-finger swipe or Tab / Shift-Tab switches. The first page's shortcut closes any of them
  "blocks": [ … ]             // stacked top to bottom
}
```

Colors are named (`amber`, `red`, `blue`, `green`, `white`, `calm` for grey) or `#rrggbb`.
Icons are SF Symbol names.

### `rows`

A list. j/k move through the rows, Return runs the selected row's action,
and clicking a row does the same.

```jsonc
{ "type": "rows", "empty": "No agents running",
  "header": "Today",                   // optional small label above the rows
  "rows": [{
  "title": "rex › loancrate",
  "subtitle": "Claude Code · Working…",
  "dot": "amber", "pulse": true,       // a status dot, pulsing if pulse is true
  "icon": "play.circle",               // an SF Symbol in place of the dot (colored by dot)
  "unread": true,                      // a blue dot in the left margin. When any row sets
                                       // unread, every row in the block keeps the margin
  "badge": { "text": "Needs you", "color": "red" },
  "time": "2026-12-11T14:22:44-05:00", // shown as now / 3m / 2h / 1d
  "trailing": "…",                     // or any short text, in place of time
  "action": "open -a Rex",             // shell command
  "close": true                        // close after the action (default true)
}]}
```

### `media`

Artwork, title, a live progress bar, and control buttons.
Buttons can have keys: `space`, `left`, `right`, or a single character.

```jsonc
{ "type": "media",
  "artwork": "https://…", "title": "Song", "subtitle": "Artist — Album",
  "position": 12.5, "duration": 199, "playing": true,  // seconds; the bar moves on its own while playing
  "action": "open -a Spotify",                           // click on the artwork or title
  "buttons": [{ "icon": "pause.fill", "action": "…", "key": "space", "large": true, "close": false }] }
```

### `gauges`

Bars that fill from 0 to 1, two to a line.

```jsonc
{ "type": "gauges", "header": "Claude limits",
  "gauges": [{
    "label": "5-hour", "value": 0.72, "text": "72%",
    "detail": "resets 6:50 PM",          // small text under the bar
    "color": "amber",
    "marker": 0.59                       // optional tick on the track, 0 to 1
  }] }
```

### `meters`

One line of small bars with text at the end. Clicking it opens the panel named in `page`.

```jsonc
{ "type": "meters", "page": "claude_usage", "text": "limit ~5:47 PM",
  "gauges": [{ "label": "5h", "value": 0.76, "text": "76%", "color": "amber" }] }
```

### `chart`

A bar chart. The bars scale to the largest. Pointing at a bar shows its `detail` in the caption.

```jsonc
{ "type": "chart", "header": "Claude Code · 14 days",
  "bars": [{ "value": 28.4, "label": "T", "detail": "Tue Dec 1 · $28.40", "color": "calm" }],
  "text": "Today $9.55 · 23.2M tokens" }  // the caption when no bar is pointed at
```

### `text`

```jsonc
{ "type": "text", "text": "Nothing here" }
```
