#!/usr/bin/env python3
"""Claude usage for the agents panel (helpers/rex_agents.py): a one-line strip
of limit meters under the agents, and a second page (PAGE) with limit gauges and
a daily token/cost chart (PANELS.md: `meters`, `gauges`, `chart`, `pages`).

  claude_usage.py          print the strip and the page (JSON), for testing

Limits come from the endpoint behind Claude Code's /usage (5-hour, 7-day and
per-model 7-day windows), using Claude Code's OAuth token from the keychain.
It only reads the token: when it has expired, the gauges go stale until Claude
Code refreshes it (refreshing here would rotate the token out from under Claude Code).
Tokens and cost per day come from ccusage (`ccusage claude daily`); the cost is
what the tokens would cost at API prices.
"""

import json
import os
import shutil
import subprocess
import sys
import time
import urllib.request
from datetime import date, datetime, timedelta, timezone

USAGE_URL = "https://api.anthropic.com/api/oauth/usage"
CCUSAGE = "ccusage@20.1.3"  # pinned, so bunx runs the cached copy without asking npm
BUNX = shutil.which("bunx") or "/opt/homebrew/bin/bunx"
DAYS = 14
# Seconds between fetches
LIMITS_EVERY = 120
CHART_EVERY = 300

# Windows: (API key, label, length in hours)
WINDOWS = [
    ("five_hour", "5-hour", 5),
    ("seven_day", "7-day", 168),
    ("seven_day_opus", "Opus 7d", 168),
    ("seven_day_sonnet", "Sonnet 7d", 168),
]
WARN, CRITICAL = 75, 90


def oauth_token():
    try:
        raw = subprocess.run(
            ["/usr/bin/security", "find-generic-password", "-s", "Claude Code-credentials", "-w"],
            capture_output=True, text=True, timeout=5,
        ).stdout
    except (OSError, subprocess.TimeoutExpired):
        raw = ""
    if not raw.strip():
        try:
            with open(os.path.expanduser("~/.claude/.credentials.json")) as f:
                raw = f.read()
        except OSError:
            return None
    try:
        creds = json.loads(raw)["claudeAiOauth"]
    except (json.JSONDecodeError, KeyError, TypeError):
        return None
    if creds.get("expiresAt") and creds["expiresAt"] / 1000 < time.time():
        return None
    return creds.get("accessToken")


def fetch_limits():
    token = oauth_token()
    if not token:
        return None
    req = urllib.request.Request(USAGE_URL, headers={
        "Authorization": f"Bearer {token}",
        "anthropic-beta": "oauth-2025-04-20",
        "User-Agent": "claude-code/2.0.0",
    })
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            return json.load(r)
    except (OSError, ValueError):
        return None


def fetch_daily():
    since = (date.today() - timedelta(days=DAYS - 1)).strftime("%Y%m%d")
    try:
        out = subprocess.run(
            [BUNX, CCUSAGE, "claude", "daily", "--json", "--offline", "--since", since],
            capture_output=True, text=True, timeout=60, cwd=os.path.expanduser("~"),
        ).stdout
        return json.loads(out).get("daily", [])
    except (OSError, subprocess.TimeoutExpired, json.JSONDecodeError, AttributeError):
        return None


def tokens(n):
    for unit, size in (("B", 1e9), ("M", 1e6), ("k", 1e3)):
        if n >= size:
            return f"{n / size:.1f}{unit}"
    return str(int(n))


def when(t, now):
    """A reset or limit time: 6:50 PM today, else Mon 1 PM."""
    t = t.astimezone()
    fmt = "%-I:%M %p" if t.date() == now.date() else "%a %-I %p"
    return t.strftime(fmt)


def gauges(limits, stale):
    now = datetime.now(timezone.utc)
    out, warnings = [], []
    for key, label, hours in WINDOWS:
        w = limits.get(key)
        if not isinstance(w, dict) or w.get("utilization") is None:
            continue
        used = float(w.get("utilization_precise") or w["utilization"])
        reset = None
        try:
            reset = datetime.fromisoformat(w["resets_at"])
        except (KeyError, TypeError, ValueError):
            pass
        length = timedelta(hours=hours)
        # elapsed share of the window: drawn as a tick, so usage past it is ahead of pace
        elapsed = None
        hit = None
        if reset:
            elapsed = min(1.0, max(0.0, 1 - (reset - now) / length))
            start = reset - length
            if used > 0 and elapsed > 0.02:
                # at the window's average rate so far, when does it reach 100%?
                at = start + (now - start) * (100 / used)
                if at < reset:
                    hit = at
        color = "green"
        detail = f"resets {when(reset, now)}" if reset else ""
        if used >= CRITICAL or w.get("locked_reason"):
            color = "red"
        elif used >= WARN or hit:
            color = "amber"
        if used >= 100 or w.get("locked_reason"):
            detail = f"limit hit · resets {when(reset, now)}" if reset else "limit hit"
            warnings.append(f"{label} limit hit")
        elif hit:
            detail = f"on pace for limit {when(hit, now)}"
            warnings.append(f"{label} {used:.0f}%")
        elif used >= WARN:
            warnings.append(f"{label} {used:.0f}%")
        out.append({
            "label": label,
            "value": used / 100,
            "text": f"{used:.0f}%",
            "detail": detail,
            "color": "calm" if stale else color,
            "marker": elapsed,
        })
    return out, warnings


def short(g):
    """Short labels for the strip: 5h, 7d, Opus, Sonnet."""
    return {"5-hour": "5h", "7-day": "7d", "Opus 7d": "Opus", "Sonnet 7d": "Sonnet"}.get(g["label"], g["label"])


def chart(daily):
    by_day = {d.get("date") or d.get("period"): d for d in daily}
    today = date.today()
    bars = []
    for i in range(DAYS - 1, -1, -1):
        day = today - timedelta(days=i)
        d = by_day.get(day.isoformat(), {})
        cost, toks = d.get("totalCost", 0) or 0, d.get("totalTokens", 0) or 0
        bars.append({
            "value": cost,
            "label": day.strftime("%a")[0],
            "detail": f"{day.strftime('%a %b %-d')} · ${cost:,.2f} · {tokens(toks)} tokens",
            "color": "white" if i == 0 else "calm",
        })
    cost = sum(d.get("totalCost", 0) or 0 for d in daily)
    toks = sum(d.get("totalTokens", 0) or 0 for d in daily)
    t = by_day.get(today.isoformat(), {})
    return {
        "type": "chart",
        "header": f"Last {DAYS} days",
        "bars": bars,
        "text": f"Today ${t.get('totalCost', 0) or 0:,.2f} · {tokens(t.get('totalTokens', 0) or 0)} tokens"
                f"   ·   {DAYS}d ${cost:,.0f} · {tokens(toks)}",
    }


class Usage:
    """Fetches on its own schedule; blocks() returns the latest."""

    def __init__(self):
        self.limits = None
        self.limits_at = 0.0   # last success
        self.limits_try = 0.0  # last attempt
        self.daily = None
        self.daily_at = 0.0

    def poll(self):
        """Fetch whatever is due; True if anything changed."""
        changed = False
        now = time.time()
        # after a failure, retry sooner
        if now - self.limits_try >= (LIMITS_EVERY if self.limits_at >= self.limits_try else 30):
            self.limits_try = now
            got = fetch_limits()
            if got is not None:
                changed = True  # the pace marker and "on pace" times move even when usage doesn't
                self.limits, self.limits_at = got, now
            elif self.limits and now - self.limits_at > 3 * LIMITS_EVERY:
                changed = True  # turns stale
        if now - self.daily_at >= CHART_EVERY:
            got = fetch_daily()
            if got is not None:
                changed |= got != self.daily
                self.daily = got
            self.daily_at = now
        return changed

    def gauges(self):
        if not self.limits:
            return [], [], False
        stale = time.time() - self.limits_at > 3 * LIMITS_EVERY
        g, warnings = gauges(self.limits, stale)
        return g, warnings, stale

    def today(self):
        t = next((d for d in self.daily or [] if (d.get("date") or d.get("period")) == date.today().isoformat()), {})
        return t.get("totalCost", 0) or 0

    def strip(self, page):
        """(the one-line block for the agents page, warnings for its subtitle)"""
        g, warnings, _ = self.gauges()
        if not g:
            return [], warnings
        # the 5-hour and 7-day windows; a per-model one only when it's the tightest
        shown = g[:2] + [x for x in g[2:] if x["value"] >= max(y["value"] for y in g[:2])]
        hot = next((x for x in g if x["color"] in ("amber", "red") and x["detail"].startswith(("on pace", "limit"))), None)
        text = (hot["detail"].replace("on pace for limit ", "limit ~") if hot
                else f"${self.today():,.2f} today" if self.daily is not None else "")
        return [{
            "type": "meters",
            "gauges": [{"label": short(x), "value": x["value"], "text": x["text"], "color": x["color"]} for x in shown],
            "text": text,
            "page": page,
        }], warnings

    def page_doc(self, pages):
        """The usage page: limit gauges and the daily chart."""
        g, warnings, stale = self.gauges()
        blocks = []
        if g:
            blocks.append({"type": "gauges", "header": "Limits" + (" · stale" if stale else ""), "gauges": g})
        if self.daily is not None:
            blocks.append(chart(self.daily))
        if not blocks:
            blocks.append({"type": "text", "text": "No usage yet"})
        return {
            "title": "Claude",
            "subtitle": warnings[0] if warnings else f"${self.today():,.2f} today",
            "width": 440,
            "pages": pages,
            "blocks": blocks,
        }


if __name__ == "__main__":
    u = Usage()
    u.poll()
    json.dump({"strip": u.strip("claude_usage"), "page": u.page_doc(["rex_agents", "claude_usage"])}, sys.stdout, indent=2)
    print()
