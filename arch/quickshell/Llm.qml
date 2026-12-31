pragma Singleton
// The local model server: Crimson, run by crimson.service (see arch/setup/crimson.sh).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string url: "http://127.0.0.1:8080"
    property bool installed: false
    property var health: null   // null while the server is down
    property var slot: null
    property int vramUsed: 0    // MiB
    property int vramTotal: 0

    readonly property int pending: health?.pending ?? 0
    readonly property bool paused: health?.asleep ?? false
    readonly property string state: !health ? "offline" : paused ? (pending > 0 || health.loaded ? "pausing" : "paused") : pending > 0 ? (health.loaded ? "working" : "loading") : health.loaded ? "ready" : "idle"
    readonly property string status: ({
            offline: "Not running",
            pausing: "Pausing after current work…",
            paused: "Paused",
            loading: "Loading…",
            working: "Working",
            ready: "Ready",
            idle: "Ready, not loaded"
        })[state]

    // Finishes accepted requests, frees the GPU, then refuses new ones
    function pause() { post("/sleep"); }
    function resume() { post("/resume"); }
    // Frees the GPU; the next request loads the model again
    function unload() { post("/unload"); }
    // Cancels everything
    function restart() { control("restart"); }
    function start() { control("start"); }

    function toggle() {
        if (state === "offline")
            start();
        else if (paused)
            resume();
        else
            pause();
    }

    function control(verb) {
        systemctl.command = ["systemctl", "--user", verb, "crimson.service"];
        systemctl.running = true;
    }

    function post(path) {
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => { if (r.readyState === XMLHttpRequest.DONE) refresh(); };
        r.open("POST", url + path);
        r.send();
        soon.restart();
    }

    // Calls back with the parsed answer, or null
    function get(path, done) {
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            try {
                if (r.status === 200)
                    data = JSON.parse(r.responseText);
            } catch (e) {}
            done(data);
        };
        r.open("GET", url + path);
        r.send();
    }

    function refresh() {
        get("/health", h => {
            health = h;
            if (h)
                installed = true;
            else if (!unit.running)
                unit.running = true;
        });
        if (Ui.panel === "llm") {
            get("/slots", s => slot = s?.[0] ?? null);
            vram.running = true;
        }
    }

    Process { id: systemctl; onExited: root.refresh() }

    Process {
        id: unit
        command: ["systemctl", "--user", "show", "crimson.service", "--property=LoadState", "--value"]
        stdout: StdioCollector { onStreamFinished: root.installed = text.trim() === "loaded" }
    }

    // The card with the most memory: "<total> <used>"
    Process {
        id: vram
        command: ["sh", "-c", "for d in /sys/class/drm/card*/device; do [ -r $d/mem_info_vram_total ] && echo $(cat $d/mem_info_vram_total $d/mem_info_vram_used); done | sort -n | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [total, used] = text.trim().split(" ").map(n => Math.round(Number(n) / 1048576));
                root.vramTotal = total || 0;
                root.vramUsed = used || 0;
            }
        }
    }

    Connections {
        target: Ui
        function onPanelChanged() { if (Ui.panel === "llm") root.refresh(); }
    }

    Timer { id: soon; interval: 250; onTriggered: root.refresh() }
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: Ui.panel === "llm" ? 1000 : 3000; onTriggered: root.refresh() }
}
