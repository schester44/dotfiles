#!/usr/bin/env python3
"""Calendar panel (⌥C): upcoming events from Dottt's agenda.json, as a notch
panel doc (PANELS.md). Run by notch_panel (panels/dottt.json).

Grouped by day; each event's calendar color is its dot (pulsing while it's on).
Clicking joins through Dottt when there's a meeting link, else opens Dottt.
Agenda format: docs/agenda-json.md in the dottt repo (see dottt_next.py).
"""

import json
import os
import shlex
import time
from datetime import date, datetime, timedelta

AGENDA = os.path.expanduser("~/Library/Application Support/Dottt/agenda.json")
SCHEMA = 1
MAX_ROWS = 8
# Show "Join" this long before a meeting starts
JOIN_LEAD = 10 * 60


def duration(seconds):
    mins = max(1, round(seconds / 60))
    h, m = divmod(mins, 60)
    if h and m:
        return f"{h}h {m}m"
    return f"{h}h" if h else f"{m}m"


def clock(dt):
    return dt.strftime("%-I:%M").replace(":00", "") + dt.strftime("%p").lower()


def day_label(d, today):
    if d == today:
        return "Today"
    if d == today + timedelta(days=1):
        return "Tomorrow"
    if d < today + timedelta(days=7):
        return d.strftime("%A")
    return d.strftime("%a, %b %-d")


def doc(blocks, subtitle):
    return {"title": "Calendar", "subtitle": subtitle, "width": 440,
            "action": "open -a Dottt", "blocks": blocks}


def main():
    try:
        with open(AGENDA) as f:
            agenda = json.load(f)
    except (OSError, ValueError):
        agenda = {}
    if agenda.get("schema") != SCHEMA:
        print(json.dumps(doc([{"type": "text", "text": "No agenda from Dottt"}], "")))
        return

    now = time.time()
    today = date.today()
    days = {}  # date -> rows, in order
    count = 0
    next_up = None
    for e in agenda.get("events", []):
        if e.get("declined") or count >= MAX_ROWS:
            continue
        start, end = e["startEpoch"], e["endEpoch"]
        if end <= now:
            continue
        s, en = datetime.fromtimestamp(start), datetime.fromtimestamp(end)
        on = start <= now < end
        join = (e.get("join") or {})
        join_url = join.get("dotttUrl") or join.get("url")

        if e.get("allDay"):
            when, trailing = "All day", ""
        else:
            when = f"{clock(s)} – {clock(en)}"
            trailing = f"{duration(end - now)} left" if on else (
                f"in {duration(start - now)}" if s.date() == today else "")
        place = (join.get("provider") or "").capitalize() if join_url else (e.get("location") or "")
        row = {
            "id": e.get("id"),
            "title": " ".join((e.get("title") or "(No title)").split()),
            "subtitle": " · ".join(p for p in (when, place) if p),
            "dot": e.get("color") or "calm",
            "pulse": on and not e.get("allDay"),
            "trailing": trailing,
            "action": f"open {shlex.quote(join_url)}" if join_url else "open -a Dottt",
        }
        if join_url and not e.get("allDay") and start - JOIN_LEAD <= now < end:
            row["badge"] = {"text": "Join", "color": "blue"}
        days.setdefault(s.date() if s.date() >= today else today, []).append(row)
        count += 1
        if next_up is None and not e.get("allDay"):
            next_up = (row["title"], trailing)

    blocks = [{"type": "rows", "header": day_label(d, today), "rows": rows} for d, rows in days.items()]
    if not blocks:
        blocks = [{"type": "text", "text": "Nothing coming up"}]
    subtitle = datetime.now().strftime("%a, %b %-d")
    if next_up and next_up[1]:
        subtitle = next_up[1] if next_up[1].endswith("left") else f"next {next_up[1]}"
    print(json.dumps(doc(blocks, subtitle)))


if __name__ == "__main__":
    main()
