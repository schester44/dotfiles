pragma Singleton
// The local model server: llama-swap, run by llama-swap.service (see arch/setup/llm.sh).
// It pushes every change, so nothing here polls it.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string url: "http://127.0.0.1:8080"
    property bool installed: false
    property bool online: false
    property bool paused: false
    property var models: []      // { id, name, state }
    property var requests: ({})  // by request id
    property int vramUsed: 0     // MiB
    property int vramTotal: 0

    readonly property int pending: Object.keys(requests).length
    // The one model that is loaded, or on its way in or out
    readonly property var current: models.find(m => m.state !== "stopped") ?? null
    readonly property bool dimmed: !online || paused

    function status(m) {
        return ({ starting: "Loading…", stopping: "Unloading…", ready: pending > 0 ? "Working" : "Ready" })[m.state] ?? "Not loaded";
    }

    // Loads a model, once the current one has finished its requests
    function load(id) { send("GET", "/upstream/" + id + "/health"); }
    // Both of these cancel running requests and free the GPU.
    // After an unload, the next request loads a model again.
    function unload() { send("POST", "/api/models/unload"); }
    function pause() { send("POST", "/api/models/pause"); }
    function resume() { send("POST", "/api/models/resume"); }

    function toggle() {
        if (!online)
            starter.running = true;
        else if (paused)
            resume();
        else
            pause();
    }

    function send(method, path) {
        const r = new XMLHttpRequest();
        r.open(method, url + path);
        r.send();
    }

    function handle(event) {
        const data = JSON.parse(event.data);
        if (event.type === "modelStatus") {
            models = data;
        } else if (event.type === "pauseChanged") {
            paused = data.paused;
        } else if (event.type === "inflight") {
            const next = data.operation === "snapshot" ? {} : Object.assign({}, requests);
            for (const r of data.requests ?? [])
                next[r.id] = r.model;
            if (data.operation === "upsert")
                next[data.request.id] = data.request.model;
            else if (data.operation === "remove")
                delete next[data.id];
            requests = next;
        }
    }

    Process {
        id: events
        running: true
        command: ["curl", "-sN", root.url + "/api/events"]
        stdout: SplitParser {
            onRead: line => {
                if (!line.startsWith("data:"))
                    return;
                root.online = root.installed = true;
                try {
                    root.handle(JSON.parse(line.slice(5)));
                } catch (e) {
                    console.warn("llama-swap event:", e);
                }
            }
        }
        onExited: {
            root.online = root.paused = false;
            root.models = [];
            root.requests = {};
            unit.running = true;
            retry.restart();
        }
    }
    Timer { id: retry; interval: 3000; onTriggered: events.running = true }

    Process { id: starter; command: ["systemctl", "--user", "start", "llama-swap.service"] }

    Process {
        id: unit
        command: ["systemctl", "--user", "show", "llama-swap.service", "--property=LoadState", "--value"]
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
    Timer { running: Ui.panel === "llm"; repeat: true; triggeredOnStart: true; interval: 1000; onTriggered: vram.running = true }
}
