pragma Singleton
// Which panel is open, on which screen, and where its pill sits.
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var panels: ["control", "sound", "bluetooth", "network", "night", "llm", "notifications", "tray", "calendar"]
    // Panels opened from another panel, which have no bar item of their own
    readonly property var inside: ({ network: "control", bluetooth: "control", night: "control" })
    property string panel: ""
    property string screen: ""
    property var trayItem: null   // whose menu the tray panel shows
    // "<screen>/<panel>" -> pill item, so the panel can line up under it
    property var pills: ({})

    function register(screen, name, item) {
        pills[screen + "/" + name] = item;
    }

    // The pill item, or null if it was never registered or has been destroyed
    // (tray icons come and go, so a registered one can go stale)
    function pill(screen, name) {
        const p = pills[screen + "/" + name];
        return p && typeof p.mapToItem === "function" ? p : null;
    }

    function pillAt(screen, x, y) {
        for (const name of panels) {
            const p = pill(screen, name);
            if (!p)
                continue;
            const o = p.mapToItem(null, 0, 0);
            if (x >= o.x && x <= o.x + p.width && y <= Theme.barHeight)
                return name;
        }
        return "";
    }

    function pillCenter(screen, name) {
        const p = pill(screen, inside[name] ?? name);
        return p ? p.mapToItem(null, p.width / 2, 0).x : 0;
    }

    // The nth bar item from the left, counting from 1 and skipping tray icons
    function nth(screen, n) {
        const x = name => pill(screen, name).mapToItem(null, 0, 0).x;
        return panels.filter(name => name !== "tray" && pill(screen, name)?.visible).sort((a, b) => x(a) - x(b))[n - 1] ?? "";
    }

    function toggle(name, onScreen) {
        if (panels.indexOf(name) < 0)
            return;
        // A bar item also closes the panels inside it
        if ((panel === name || inside[panel] === name) && screen === onScreen) {
            panel = "";
        } else {
            screen = onScreen;
            panel = name;
        }
    }

    // Switch panels on the screen that already has one open
    function show(name) {
        panel = name;
    }

    function toggleTray(item, onScreen, icon) {
        const same = panel === "tray" && trayItem === item;
        register(onScreen, "tray", icon);
        trayItem = item;
        if (same)
            panel = "";
        else if (panel !== "tray")
            toggle("tray", onScreen);
    }

    function close() {
        panel = "";
    }
}
