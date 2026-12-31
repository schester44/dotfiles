pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.filter(d => d.type === DeviceType.Wired)
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: wifi ? [...wifi.networks.values].filter(n => n.name).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
    readonly property var current: networks.find(n => n.connected) ?? null
    readonly property string icon: wired.some(d => d.connected) ? "ethernet" : current ? signalIcon(current) : "wifi-off"

    function signalIcon(n) {
        return n.signalStrength > 0.6 ? "wifi" : n.signalStrength > 0.3 ? "wifi-mid" : "wifi-low";
    }

    function isOpen(n) {
        return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe;
    }

    function speed(mbps) {
        return mbps >= 1000 ? (mbps / 1000) + " Gbps" : mbps + " Mbps";
    }
}
