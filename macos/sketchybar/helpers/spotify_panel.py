#!/usr/bin/env python3
"""Now-playing panel for the Spotify chip: prints a notch panel doc (PANELS.md).
Run by notch_panel (panels/spotify.json) when the panel opens and every second while it's open."""

import json
import subprocess

SEP = "\x1f"
QUERY = f'''
tell application "Spotify"
    if player state is stopped then return "stopped"
    set t to current track
    return (player state as string) & "{SEP}" & (name of t) & "{SEP}" & (artist of t) & "{SEP}" & (album of t) ¬
        & "{SEP}" & (artwork url of t) & "{SEP}" & (player position as string) & "{SEP}" & ((duration of t) as string)
end tell
'''


def tell(cmd):
    return f"osascript -e 'tell application \"Spotify\" to {cmd}'"


def main():
    running = subprocess.run(["pgrep", "-x", "Spotify"], capture_output=True).returncode == 0
    out = ""
    if running:
        out = subprocess.run(["osascript", "-e", QUERY], capture_output=True, text=True).stdout.strip()
    parts = out.split(SEP)
    if len(parts) != 7:
        print(json.dumps({
            "title": "Spotify",
            "subtitle": "Not playing",
            "width": 380,
            "blocks": [{"type": "rows", "rows": [{
                "title": "Open Spotify", "icon": "play.circle", "action": "open -a Spotify",
            }]}],
        }))
        return
    state, name, artist, album, art, pos, dur = parts
    playing = state == "playing"
    print(json.dumps({
        "title": "Spotify",
        "subtitle": "Playing" if playing else "Paused",
        "width": 380,
        # clicking the top band, where the panel covers the chip: same as clicking the chip
        "action": tell("playpause"),
        "blocks": [{
            "type": "media",
            "artwork": art,
            "title": name,
            "subtitle": f"{artist} — {album}" if album else artist,
            "position": float(pos.replace(",", ".")),
            "duration": int(dur) / 1000,
            "playing": playing,
            "action": "open -a Spotify",
            "buttons": [
                {"icon": "backward.fill", "action": tell("previous track"), "key": "left"},
                {"icon": "pause.fill" if playing else "play.fill", "action": tell("playpause"), "key": "space", "large": True},
                {"icon": "forward.fill", "action": tell("next track"), "key": "right"},
            ],
        }],
    }))


if __name__ == "__main__":
    main()
