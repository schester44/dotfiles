pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property var devices: adapter?.devices.values ?? []
    readonly property var mine: devices.filter(d => d.paired || d.bonded).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    // Unnamed devices report their address as a name; hide those
    readonly property var nearby: devices.filter(d => !d.paired && !d.bonded && d.deviceName)
    readonly property var connected: devices.filter(d => d.connected)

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
