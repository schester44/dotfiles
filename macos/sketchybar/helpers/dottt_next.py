#!/usr/bin/env python3
"""Print the current/next calendar event from Dottt's agenda.json, Dottt-style.

  in progress:      "Standup<TAB>12m left"
  later today:      "Honeycomb<TAB>in 1h 7m"
  nothing today:    (empty line; the bar item hides)

Title and time are tab-separated so the bar item can hide the title.

Reads ~/Library/Application Support/Dottt/agenda.json, the export Dottt
(0.14.0+) keeps for other tools. Format: docs/agenda-json.md in the dottt
repo. Anything unexpected (missing file, unknown schema) prints an empty line
so the item hides instead of showing garbage.
"""

import json
import os
import time
from datetime import datetime

AGENDA = os.path.expanduser("~/Library/Application Support/Dottt/agenda.json")
SCHEMA = 1
MAX_TITLE = 22


def duration(seconds):
    mins = max(1, round(seconds / 60))
    h, m = divmod(mins, 60)
    if h and m:
        return f"{h}h {m}m"
    return f"{h}h" if h else f"{m}m"


def title(event):
    s = " ".join((event.get("title") or "(No title)").split())
    return s if len(s) <= MAX_TITLE else s[: MAX_TITLE - 1].rstrip() + "…"


def main():
    with open(AGENDA) as f:
        agenda = json.load(f)
    if agenda.get("schema") != SCHEMA:
        print()
        return

    now = time.time()
    today = datetime.fromtimestamp(now).date()

    # Same events Dottt's menu bar counts down to: timed, not declined.
    # The file is already sorted by start.
    for e in agenda.get("events", []):
        if e.get("allDay") or e.get("declined"):
            continue
        start, end = e["startEpoch"], e["endEpoch"]
        if start <= now < end:
            print(f"{title(e)}\t{duration(end - now)} left")
            return
        if start > now:
            if datetime.fromtimestamp(start).date() == today:
                print(f"{title(e)}\tin {duration(start - now)}")
            else:
                print()
            return
    print()


if __name__ == "__main__":
    try:
        main()
    except Exception:
        print()
