pragma Singleton
// Night light, through hyprsunset. It also turns itself on and off on the
// schedule in ~/.config/hypr/hyprsunset.conf, so check back regularly.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool available: false
    property bool on: false
    property int kelvin: 4000
    readonly property int coolest: 6000
    readonly property int warmest: 2500
    readonly property real warmth: (coolest - kelvin) / (coolest - warmest)

    function setOn(v) {
        on = v;
        send();
    }

    function setWarmth(v) {
        kelvin = Math.round((coolest - Math.max(0, Math.min(1, v)) * (coolest - warmest)) / 50) * 50;
        on = true;
        send();
    }

    // While dragging, only the newest value matters
    property bool again: false
    function send() {
        if (setter.running) {
            again = true;
            return;
        }
        setter.command = on ? ["hyprctl", "hyprsunset", "temperature", String(kelvin)] : ["hyprctl", "hyprsunset", "identity"];
        setter.running = true;
    }

    Process {
        id: setter
        onExited: {
            if (root.again) {
                root.again = false;
                root.send();
            }
        }
    }

    // "true|false", then the temperature
    Process {
        id: reader
        command: ["sh", "-c", "hyprctl hyprsunset identity get && echo && hyprctl hyprsunset temperature"]
        stdout: StdioCollector {
            onStreamFinished: {
                const identity = /\b(true|false)\b/.exec(text);
                const temp = /\b(\d{4,5})\b/.exec(text);
                root.available = identity !== null;
                if (setter.running || !identity)
                    return;
                root.on = identity[1] === "false";
                if (root.on && temp)
                    root.kelvin = Number(temp[1]);
            }
        }
    }

    Timer { running: true; repeat: true; triggeredOnStart: true; interval: 30000; onTriggered: reader.running = true }
}
