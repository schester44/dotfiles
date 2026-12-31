pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property var nodes: Pipewire.nodes.values
    readonly property var sinks: nodes.filter(n => n.type === PwNodeType.AudioSink)
    readonly property var sources: nodes.filter(n => n.type === PwNodeType.AudioSource)
    readonly property var apps: nodes.filter(n => n.type === PwNodeType.AudioOutStream)

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? true
    readonly property string icon: muted || volume === 0 ? "volume-x" : volume < 0.5 ? "volume-1" : "volume-2"

    // Volumes are only readable on tracked nodes
    PwObjectTracker {
        objects: [...root.sinks, ...root.sources, ...root.apps]
    }

    function toggleMute(node) {
        if (node?.audio)
            node.audio.muted = !node.audio.muted;
    }

    function setVolume(node, v) {
        if (!node?.audio)
            return;
        node.audio.volume = Math.max(0, Math.min(1, v));
        if (v > 0)
            node.audio.muted = false;
    }

    function step(steps) {
        setVolume(sink, volume + steps * 0.02);
    }

    // "Built-in Audio Analog Stereo" -> "Built-in Audio"
    function label(node) {
        const p = node?.properties ?? {};
        const d = node?.description || node?.nickname || node?.name || "Unknown";
        if (/hdmi|displayport/i.test(node?.name ?? "") && node?.nickname)
            return node.nickname;
        return d.replace(/ (Analog|Digital) (Stereo|Mono|Surround).*$/, "");
    }

    function deviceIcon(node) {
        const s = ((node?.name ?? "") + " " + (node?.description ?? "")).toLowerCase();
        if (/hdmi|displayport/.test(s))
            return "monitor";
        if (/bluez|headphone|headset|airpod|buds/.test(s))
            return "headphones";
        return "speaker";
    }
}
