#!/usr/bin/env python3
"""Watch Rex for agents (programs reporting OSC 7501 status, such as Claude Code
and pi) across every session, on this machine's server and on every host in
`rex hosts` (via `rex -S HOST`), and publish them for the rex_agents bar item.

  rex_agents.py            run the watcher (one instance; later ones exit)
  rex_agents.py seen BLOCK clear BLOCK's unread flag in the running watcher

Writes STATE (JSON) and triggers the sketchybar event EVENT on every change.

Rex keeps its own unread dots in the app, out of reach of the API, so this
mirrors them: an agent is unread when its state changes (other than into
"working") while it isn't the focused pane of its session's active tab, and is
read again once it is focused (or `seen` is sent, as clicking it in the bar does).
"""

import fcntl
import glob
import hashlib
import json
import os
import queue
import re
import shlex
import shutil
import subprocess
import struct
import sys
import threading
import time
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import claude_usage  # noqa: E402

CACHE = os.path.expanduser("~/.cache/sketchybar")
STATE = os.path.join(CACHE, "rex_agents.json")
# The notch panel's content (helpers/notch_panel.swift, PANELS.md)
PANEL = os.path.join(CACHE, "panels", "rex_agents.json")
PANEL_ROWS = 10
# The Claude usage page, after the agents (claude_usage.py)
USAGE_PANEL = os.path.join(CACHE, "panels", "claude_usage.json")
PAGES = ["rex_agents", "claude_usage"]
LOCK = os.path.join(CACHE, "rex_agents.lock")
FIFO = os.path.join(CACHE, "rex_agents.fifo")
EVENT = "rex_agents_change"
REX_APP_BIN = os.path.expanduser(
    "~/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
)
REX = os.environ.get("REX_BIN") or shutil.which("rex") or REX_APP_BIN
SKETCHYBAR = shutil.which("sketchybar") or "/opt/homebrew/bin/sketchybar"
# Seconds between sweeps for agents whose program died without clearing its status
SWEEP = 30
# Remote hosts: per-call connection limit, and seconds between reconnect attempts
REMOTE_TIMEOUT = "8s"
REMOTE_RETRY = 30
# Coalesce bursts of changes into one write + trigger
DEBOUNCE = 0.15
# Seconds between checks for due Claude usage fetches (claude_usage.py sets their pace)
USAGE_POLL = 30
STATE_ORDER = {"blocked": 0, "error": 1, "working": 2, "done": 3, "idle": 4}

# The bar icon: a 3x3 grid of dots, one per agent, in points (drawn at 2x)
GRID, DOT, GAP = 3, 4.0, 1.75
DOT_COLORS = {
    "working": (255, 159, 10, 255),
    "blocked": (255, 69, 58, 255),
    "error": (255, 69, 58, 255),
    "unread": (10, 132, 255, 255),
    "calm": (255, 255, 255, 105),
    "empty": (255, 255, 255, 30),
}

events = queue.Queue()


def png(width, height, rows):
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    raw = b"".join(b"\x00" + row for row in rows)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def grid_icon(colors):
    """Render the dot grid (row-major colors, padded with empty) to a cached PNG; returns its path.
    The name carries a hash: SketchyBar caches images by path."""
    colors = (colors + [DOT_COLORS["empty"]] * GRID * GRID)[: GRID * GRID]
    key = hashlib.sha1(repr(colors).encode()).hexdigest()[:12]
    path = os.path.join(CACHE, f"rex_agents_icon_{key}.png")
    if os.path.exists(path):
        return path
    scale, ss = 2, 4
    size = round((GRID * DOT + (GRID - 1) * GAP) * scale)
    r = DOT / 2
    rows = []
    for py in range(size):
        row = bytearray()
        for px in range(size):
            pixel = (0, 0, 0, 0)
            for i, c in enumerate(colors):
                cx = (i % GRID) * (DOT + GAP) + r
                cy = (i // GRID) * (DOT + GAP) + r
                if abs((px + 0.5) / scale - cx) > r + 1 or abs((py + 0.5) / scale - cy) > r + 1:
                    continue
                hits = sum(
                    ((px + (sx + 0.5) / ss) / scale - cx) ** 2 + ((py + (sy + 0.5) / ss) / scale - cy) ** 2 <= r * r
                    for sy in range(ss) for sx in range(ss)
                )
                if hits:
                    pixel = (c[0], c[1], c[2], round(c[3] * hits / (ss * ss)))
                break
            row += bytes(pixel)
        rows.append(bytes(row))
    for old in glob.glob(os.path.join(CACHE, "rex_agents_icon_*.png")):
        os.unlink(old)
    with open(path, "wb") as f:
        f.write(png(size, size, rows))
    return path




def rex_cmd(host, *args):
    """A rex command line for HOST (a `rex hosts` label), or this machine's server if None."""
    remote = ["-S", host, "--timeout", REMOTE_TIMEOUT] if host else []
    return [REX, "--autostart=false", *remote, *args]


def rex(*args, host=None, timeout=None):
    timeout = timeout or (12 if host else 5)
    try:
        out = subprocess.run(
            rex_cmd(host, *args),
            capture_output=True, text=True, timeout=timeout,
        )
        return json.loads(out.stdout) if out.returncode == 0 and out.stdout.strip() else None
    except (subprocess.TimeoutExpired, json.JSONDecodeError, OSError):
        return None


def remote_hosts():
    """Labels of the hosts in `rex hosts`, one per endpoint set (two labels for the same
    server would show its agents twice), preferring a name over a bare address."""
    listed = rex("hosts", "--json") or {}
    by_endpoint = {}
    for h in listed.get("hosts", []):
        h = h.get("host", {})
        label, endpoints = h.get("label"), tuple(sorted(h.get("endpoints") or []))
        if not label or not endpoints:
            continue
        prev = by_endpoint.get(endpoints)
        if prev is None or (re.fullmatch(r"[\d.:]+", prev) and not re.fullmatch(r"[\d.:]+", label)):
            by_endpoint[endpoints] = label
    return set(by_endpoint.values())


wanted_hosts = set()  # remote server streams run while their host is in here


def stream(key, args, host=None):
    """Run `rex events ARGS --json` and feed its lines to the queue, restarting it if it dies.
    A server stream's key is ("server", host); a session stream's is its session id."""
    server = isinstance(key, tuple)
    while True:
        if host:
            if server and host not in wanted_hosts:
                return
            # check the host off the main loop: an unreachable one takes the whole timeout
            if server and rex("ls", "--json", host=host, timeout=15) is None:
                time.sleep(REMOTE_RETRY)
                continue
        try:
            proc = subprocess.Popen(
                rex_cmd(host, "events", "--json", *args),
                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True,
            )
            events.put(("stream_up", key, None))
            for line in proc.stdout:
                try:
                    events.put(("event", key, json.loads(line)))
                except json.JSONDecodeError:
                    pass
            proc.wait()
        except OSError:
            pass
        events.put(("stream_down", key, None))
        if not server:
            return  # the server stream restarts session streams that still exist
        time.sleep(REMOTE_RETRY if host else 3)


def fifo_reader():
    if os.path.exists(FIFO):
        os.unlink(FIFO)
    os.mkfifo(FIFO)
    while True:
        with open(FIFO) as f:  # blocks until a writer opens it
            for line in f:
                parts = line.split()
                if len(parts) == 2 and parts[0] == "seen":
                    events.put(("seen", parts[1], None))


def usage_poller(usage):
    while True:
        try:
            if usage.poll():
                events.put(("usage", None, None))
        except Exception:
            pass
        time.sleep(USAGE_POLL)


def pid_alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True


class Watcher:
    def __init__(self, usage):
        self.usage = usage
        # Session and block ids are UUIDs, unique across servers, so they key these
        # directly; each session records its host (None for this machine's server).
        self.sessions = {}  # sid -> {host, label, active_window, focus: {wid: bid}, windows: {wid: label}, blocks}
        self.agents = {}    # bid -> {sid, wid, record, unread}
        self.app_clients = {}  # host -> the Rex app's client id on that server
        self.hosts = set()     # remote hosts being watched
        self.up = set()        # remote hosts whose server stream is connected
        self.dirty = True

    # --- hosts

    def sync_hosts(self):
        hosts = remote_hosts()
        wanted_hosts.clear()
        wanted_hosts.update(hosts)
        for host in hosts - self.hosts:
            threading.Thread(target=stream, args=(("server", host), [], host), daemon=True).start()
        for host in self.hosts - hosts:
            self.drop_host(host)
        self.hosts = hosts

    def drop_host(self, host):
        self.up.discard(host)
        for sid in [s for s, sess in self.sessions.items() if sess["host"] == host]:
            self.remove_session(sid)

    # --- sessions and views

    def sync_sessions(self, host=None):
        listed = rex("ls", "--json", host=host)
        if listed is None:
            return
        seen = set()
        for s in listed.get("sessions", []):
            sid = s["session_id"]
            seen.add(sid)
            if sid not in self.sessions:
                self.add_session(sid, s.get("label", ""), host)
            else:
                self.sessions[sid]["label"] = s.get("label", "")
        for sid in [s for s, sess in self.sessions.items() if sess["host"] == host]:
            if sid not in seen:
                self.remove_session(sid)
        self.find_app_client(host)
        self.dirty = True

    def find_app_client(self, host=None):
        # the Rex app connects to each server it shows sessions of, with an id per server
        self.app_clients.pop(host, None)
        clients = rex("client", "ls", "--json", host=host) or {}
        for c in clients.get("clients", []):
            if c.get("info", {}).get("kind") == "app" and c.get("connection_state") == "connected":
                self.app_clients[host] = c["client_id"]
                return

    def add_session(self, sid, label, host=None):
        self.sessions[sid] = {"host": host, "label": label, "active_window": None,
                              "focus": {}, "windows": {}, "blocks": {}}
        threading.Thread(target=stream, args=(sid, ["-s", sid], host), daemon=True).start()
        self.refresh_view(sid, scan=True)

    def remove_session(self, sid):
        self.sessions.pop(sid, None)
        for bid in [b for b, a in self.agents.items() if a["sid"] == sid]:
            del self.agents[bid]
        self.dirty = True

    def refresh_view(self, sid, scan=False):
        sess = self.sessions.get(sid)
        if sess is None:
            return
        view = rex("api", "call", "-s", sid, "session.view", host=sess["host"])
        if view is None:
            return
        sess["label"] = view.get("label", sess["label"])
        sess["active_window"] = view.get("active_window_id")
        sess["focus"], sess["windows"], sess["blocks"] = {}, {}, {}
        for i, w in enumerate(view.get("windows", []), 1):
            wid = w["window_id"]
            sess["windows"][wid] = w.get("label") or f"Tab {i}"
            sess["focus"][wid] = w.get("focused_block_id")
            for layer in w.get("layers", []):
                for b in layer.get("blocks", []):
                    sess["blocks"][b["block_id"]] = wid
        # drop agents whose pane closed or left the session; move the ones that changed tab
        for bid, a in list(self.agents.items()):
            if a["sid"] == sid:
                if bid not in sess["blocks"]:
                    del self.agents[bid]
                else:
                    a["wid"] = sess["blocks"][bid]
        if scan:
            for bid in sess["blocks"]:
                self.refresh_status(sid, bid, initial=True)
        focused = self.focused(sid)
        if focused in self.agents and self.agents[focused]["unread"]:
            self.agents[focused]["unread"] = False
        self.dirty = True

    def focused(self, sid):
        sess = self.sessions.get(sid)
        if not sess or not sess["active_window"]:
            return None
        return sess["focus"].get(sess["active_window"])

    # --- agent status

    def refresh_status(self, sid, bid, initial=False):
        sess = self.sessions.get(sid)
        if sess is None or bid not in sess["blocks"]:
            return
        res = rex("block", "call", "-s", sid, "-b", bid, "program_status", host=sess["host"])
        records = (res or {}).get("records") or []
        # the root record (no id) speaks for the program; else the first one
        record = next((r for r in records if not r.get("id")), records[0] if records else None)
        owner = (record or {}).get("owner") or {}
        # (a remote owner's pid is on its host, so only local ones can be checked)
        dead = not sess["host"] and owner.get("pid") and not pid_alive(owner["pid"])
        if record is None or dead:
            if self.agents.pop(bid, None) is not None:
                self.dirty = True
            return
        prev = self.agents.get(bid)
        unread = prev["unread"] if prev else False
        old_state = prev["record"].get("state") if prev else None
        new_state = record.get("state", "idle")
        if not initial and new_state != old_state and new_state != "working" and bid != self.focused(sid):
            unread = True
        self.agents[bid] = {"sid": sid, "wid": sess["blocks"][bid], "record": record, "unread": unread}
        self.dirty = True

    def sweep(self):
        for bid, a in list(self.agents.items()):
            if self.sessions.get(a["sid"], {}).get("host"):
                continue  # remote: the pid is on its host
            pid = (a["record"].get("owner") or {}).get("pid")
            if pid and not pid_alive(pid):
                del self.agents[bid]
                self.dirty = True

    # --- events

    def on_event(self, key, ev):
        t = ev.get("type")
        if isinstance(key, tuple):  # ("server", host)
            host = key[1]
            if t in ("session_created", "session_destroyed", "session_label_changed", "session_moved"):
                self.sync_sessions(host)
            elif t in ("client_joined", "client_left", "client_changed"):
                self.find_app_client(host)
            return
        if t != "session_event":
            return
        inner = ev.get("payload", {}).get("event", {})
        it = inner.get("type")
        p = inner.get("payload", {})
        sid = ev["payload"].get("session_id", key)
        if it == "block_event" and p.get("name") == "program_status_changed":
            self.refresh_status(sid, p["block_id"])
        elif it in ("session_view_changed", "block_closed", "window_closed", "block_created"):
            self.refresh_view(sid)
        elif it == "session_label_changed" and sid in self.sessions:
            self.sessions[sid]["label"] = p.get("label", self.sessions[sid]["label"])
            self.dirty = True

    def seen(self, bid):
        if bid in self.agents and self.agents[bid]["unread"]:
            self.agents[bid]["unread"] = False
            self.dirty = True

    # --- output

    def publish(self):
        rows = []
        for bid, a in self.agents.items():
            sess = self.sessions.get(a["sid"], {})
            r = a["record"]
            rows.append({
                "block_id": bid,
                "host": sess.get("host") or "",
                "session_id": a["sid"],
                "session": sess.get("label", ""),
                "window_id": a["wid"],
                "window": sess.get("windows", {}).get(a["wid"], ""),
                "app": r.get("effective_app") or r.get("app") or "",
                "state": r.get("state", "idle"),
                "kind": r.get("kind", ""),
                "msg": r.get("msg") or r.get("title") or "",
                "progress": r.get("progress"),
                "updated_at": r.get("updated_at", ""),
                "unread": a["unread"],
            })
        rows.sort(key=lambda r: (STATE_ORDER.get(r["state"], 9), not r["unread"], r["host"], r["session"], r["window"]))
        counts = {}
        for r in rows:
            counts[r["state"]] = counts.get(r["state"], 0) + 1
        # grid order is stable (by place, not state) so dots don't jump around
        placed = sorted(rows, key=lambda r: (r["host"], r["session"], r["window"], r["block_id"]))
        dots = []
        for r in placed:
            if r["state"] in ("blocked", "error", "working"):
                dots.append(DOT_COLORS[r["state"]])
            else:
                dots.append(DOT_COLORS["unread" if r["unread"] else "calm"])
        write_json(STATE, {
            "icon": grid_icon(dots),
            "agents": rows,
            "counts": counts,
            "unread": sum(r["unread"] for r in rows),
        })
        write_json(PANEL, self.panel_doc(rows, counts))
        write_json(USAGE_PANEL, self.usage.page_doc(PAGES))
        subprocess.run([SKETCHYBAR, "--trigger", EVENT], stderr=subprocess.DEVNULL)
        self.dirty = False


    # --- the notch panel

    def jump_action(self, r):
        """Show the agent's session and tab in the Rex app, focus its pane, bring Rex
        forward and mark it read."""
        q = shlex.quote
        host = r["host"] or None
        rx = " ".join(q(a) for a in rex_cmd(host))
        cmds = []
        app = self.app_clients.get(host)
        if app:
            cmds.append(f"{rx} -C {q(app)} do session.select "
                        f"session_id={q(r['session_id'])} window_id={q(r['window_id'])}")
        cmds.append(f"{rx} focus -s {q(r['session_id'])} {q(r['block_id'])}")
        cmds.append("open -a Rex")
        cmds.append(f"/usr/bin/python3 -I {q(os.path.abspath(__file__))} seen {q(r['block_id'])}")
        return "; ".join(cmds)

    def panel_doc(self, rows, counts):
        def title(r):
            # Rex names unlabeled tabs "Window <id>"
            w = r["window"]
            parts = [r["session"]]
            if r["host"] and r["host"] != r["session"]:
                parts.insert(0, r["host"])
            if w and w != r["session"] and not re.fullmatch(r"Window [0-9a-f]+", w):
                parts.append(w)
            return " › ".join(parts)

        def detail(r):
            if r["msg"]:
                return r["msg"]
            if r["state"] == "blocked":
                return {"permission": "Waiting for permission", "question": "Has a question",
                        "auth": "Needs credentials"}.get(r["kind"], "Needs your input")
            return {"working": "Working…", "done": "Finished", "error": "Failed"}.get(r["state"], "Idle")

        items = []
        for r in rows[:PANEL_ROWS]:
            app = {"claude-code": "Claude Code", "": "Agent"}.get(r["app"], r["app"])
            item = {
                "id": r["block_id"],
                "title": title(r),
                "subtitle": f"{app} · {detail(r)}",
                "dot": {"working": "amber", "blocked": "red", "error": "red"}.get(r["state"], "calm"),
                "pulse": r["state"] == "working",
                "unread": r["unread"],
                "time": r["updated_at"],
                "action": self.jump_action(r),
            }
            if r["state"] in ("blocked", "error"):
                item["badge"] = {"text": "Error" if r["state"] == "error" else "Needs you", "color": "red"}
            items.append(item)

        needs = counts.get("blocked", 0) + counts.get("error", 0)
        parts = []
        if needs:
            parts.append(f"{needs} need{'s' if needs == 1 else ''} you")
        if counts.get("working"):
            parts.append(f"{counts['working']} working")
        usage, _ = self.usage.strip(PAGES[1])  # the strip shows the warnings itself
        summary = " · ".join(parts) or ("all quiet" if rows else "none")
        return {
            "title": "Agents",
            "subtitle": summary,
            "width": 440,
            "pages": PAGES,
            "blocks": [{"type": "rows", "empty": "No agents running", "rows": items}] + usage,
        }


def write_json(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(data, f)
    os.replace(tmp, path)


def run():
    os.makedirs(CACHE, exist_ok=True)
    lock = open(LOCK, "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return  # already running
    threading.Thread(target=fifo_reader, daemon=True).start()
    threading.Thread(target=stream, args=(("server", None), []), daemon=True).start()

    usage = claude_usage.Usage()
    threading.Thread(target=usage_poller, args=(usage,), daemon=True).start()
    w = Watcher(usage)
    w.sync_sessions()
    w.sync_hosts()  # remote hosts come in as their streams connect
    w.publish()
    last_sweep = time.monotonic()
    while True:
        try:
            kind, key, ev = events.get(timeout=DEBOUNCE if w.dirty else SWEEP)
        except queue.Empty:
            kind = None
        if kind == "event":
            w.on_event(key, ev)
        elif kind == "seen":
            w.seen(key)
        elif kind == "usage":
            w.dirty = True
        elif kind == "stream_up" and isinstance(key, tuple):
            host = key[1]
            if host:
                w.up.add(host)
            w.sync_sessions(host)  # (re)connected: catch up on what we missed
        elif kind == "stream_down" and isinstance(key, tuple):
            host = key[1]
            if host:
                w.drop_host(host)
            else:
                for sid in [s for s, sess in w.sessions.items() if not sess["host"]]:
                    w.remove_session(sid)
        elif kind == "stream_down" and key in w.sessions:
            w.remove_session(key)
        if time.monotonic() - last_sweep > SWEEP:
            w.sweep()
            w.sync_hosts()
            # picks up sessions whose stream dropped
            for host in [None, *w.up]:
                w.sync_sessions(host)
            last_sweep = time.monotonic()
        if w.dirty and events.empty():
            w.publish()


def send_seen(bid):
    try:
        fd = os.open(FIFO, os.O_WRONLY | os.O_NONBLOCK)
    except OSError:
        return  # watcher not running
    with os.fdopen(fd, "w") as f:
        f.write(f"seen {bid}\n")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "seen":
        send_seen(sys.argv[2])
    else:
        run()
