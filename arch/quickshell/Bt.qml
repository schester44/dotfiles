pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

Singleton {
    id: root

    readonly property var adapters: [...Bluetooth.adapters.values].sort((a, b) => a.adapterId.localeCompare(b.adapterId))
    readonly property bool several: adapters.length > 1
    readonly property bool enabled: adapters.some(a => a.enabled)

    // The adapter that finds and pairs new devices: the one picked in the panel,
    // else one in use, else a built-in one
    property string chosen: ""
    readonly property BluetoothAdapter adapter: {
        const on = adapters.filter(a => a.enabled);
        const from = on.length > 0 ? on : adapters;
        return from.find(a => a.adapterId === chosen) ?? from.find(a => connectedTo(a) > 0) ?? from.find(a => info[a.adapterId]?.builtIn) ?? Bluetooth.defaultAdapter;
    }

    // adapterId -> { vendor, builtIn }. BlueZ only calls them "archbox" and "archbox #2"
    property var info: ({})

    readonly property var devices: adapters.filter(a => a.enabled).reduce((all, a) => [...all, ...a.devices.values], [])
    readonly property var mine: devices.filter(d => d.paired || d.bonded).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    // Unnamed devices report their address as a name; hide those
    readonly property var nearby: (adapter?.devices.values ?? []).filter(d => !d.paired && !d.bonded && d.deviceName)
    readonly property var connected: devices.filter(d => d.connected)

    Process {
        id: lookup
        running: true
        command: ["sh", "-c", `
            for h in /sys/class/bluetooth/hci*; do
                case "\${h##*/}" in *:*) continue ;; esac
                usb=$(readlink -f "$h/device/..")
                printf '%s\\t%s\\t%s\\n' "\${h##*/}" "$(cat "$usb/removable" 2>/dev/null)" \
                    "$(udevadm info -q property --property=ID_VENDOR_FROM_DATABASE --value "$usb" 2>/dev/null)"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.split("\n").filter(l => l)) {
                    const [id, removable, vendor] = line.split("\t");
                    found[id] = { vendor: (vendor ?? "").split(/[ ,]/)[0].replace("ASUSTek", "ASUS"), builtIn: removable !== "removable" };
                }
                root.info = found;
            }
        }
    }
    Connections {
        target: Bluetooth.adapters
        function onValuesChanged() { lookup.running = true; }
    }

    function connectedTo(a) {
        return a.devices.values.filter(d => d.connected).length;
    }

    // "Intel", or "Intel hci1" if both are from the same company
    function adapterName(a) {
        const vendor = info[a.adapterId]?.vendor;
        if (!vendor)
            return a.adapterId;
        return adapters.some(o => o !== a && info[o.adapterId]?.vendor === vendor) ? vendor + " " + a.adapterId : vendor;
    }

    function adapterStatus(a) {
        const parts = [info[a.adapterId]?.builtIn ?? true ? "Built in" : "USB dongle"];
        if (!a.enabled)
            parts.push("off");
        else if (connectedTo(a) > 0)
            parts.push(connectedTo(a) + " connected");
        return parts.join(" · ");
    }

    function setEnabled(on) {
        if (on && adapter)
            adapter.enabled = true;
        else
            adapters.forEach(a => a.enabled = false);
    }

    function icon(d) {
        const s = d.icon ?? "";
        if (/headset|headphone/.test(s))
            return "headphones";
        if (/audio/.test(s))
            return "speaker";
        if (/keyboard/.test(s))
            return "keyboard";
        if (/mouse|tablet/.test(s))
            return "mouse";
        if (/gaming/.test(s))
            return "gamepad";
        if (/phone/.test(s))
            return "phone";
        if (/computer|video/.test(s))
            return "monitor";
        return "bluetooth";
    }

    function status(d) {
        if (d.pairing)
            return "Pairing…";
        if (d.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (d.connected)
            return d.batteryAvailable ? "Connected · " + Math.round(d.battery * 100) + "%" : "Connected";
        return d.paired ? "Not connected" : "Click to pair";
    }
}
