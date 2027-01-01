import QtQuick
import Quickshell
import Quickshell.Bluetooth

PanelBody {
    id: root
    title: "Bluetooth"
    back: "control"

    readonly property bool scanning: Bt.adapter?.discovering ?? false

    trailing: Toggle {
        y: 2
        visible: Bt.adapters.length > 0
        checked: Bt.enabled
        onToggled: Bt.setEnabled(!Bt.enabled)
    }

    function scan(on) {
        for (const a of Bt.adapters) {
            const use = on && a === Bt.adapter;
            if (a.discovering !== use) {
                a.pairable = use;
                a.discovering = use;
            }
        }
    }

    // Scanning interferes with Bluetooth audio, so never leave it running
    Component.onDestruction: scan(false)
    Connections {
        target: Bt
        function onAdapterChanged() { root.scan(false); }
    }

    Label {
        visible: !Bt.enabled || (Bt.mine.length === 0 && Bt.nearby.length === 0 && !root.scanning)
        width: parent.width
        height: 72
        horizontalAlignment: Text.AlignHCenter
        color: Theme.text2
        text: Bt.enabled ? "No devices yet" : Bt.adapter ? "Bluetooth is off" : "No Bluetooth adapter found"
    }

    Repeater {
        model: Bt.enabled ? Bt.mine : []
        ListRow {
            id: row
            required property var modelData
            property bool confirming: false
            icon: Bt.icon(modelData)
            title: modelData.name
            subtitle: Bt.status(modelData) + (Bt.several && modelData.adapter ? " · " + Bt.adapterName(modelData.adapter) : "")
            active: modelData.connected
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()

            HoverHandler { id: hover }
            Timer { running: row.confirming; interval: 2500; onTriggered: row.confirming = false }

            IconButton {
                visible: hover.hovered && !row.confirming
                icon: "x"
                onClicked: row.confirming = true
            }
            TextButton {
                visible: row.confirming
                text: "Forget?"
                onClicked: row.modelData.forget()
            }
        }
    }

    Section { visible: Bt.enabled && (root.scanning || Bt.nearby.length > 0); text: root.scanning ? "Looking for devices…" : "Nearby" }

    ListView {
        visible: Bt.enabled && count > 0
        width: parent.width
        height: Math.min(contentHeight, 260)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Bt.nearby
        delegate: ListRow {
            id: found
            required property var modelData
            width: ListView.view.width
            icon: Bt.icon(modelData)
            title: modelData.name
            subtitle: Bt.status(modelData)
            onClicked: modelData.pairing ? modelData.cancelPair() : modelData.pair()

            // Trust it, so it can reconnect by itself, then connect
            Connections {
                target: found.modelData
                function onPairedChanged() {
                    if (found.modelData.paired) {
                        found.modelData.trusted = true;
                        found.modelData.connect();
                    }
                }
            }
        }
    }

    Item { visible: Bt.enabled; width: 1; height: 8 }

    TextButton {
        visible: Bt.enabled
        width: parent.width
        height: 36
        radius: 12
        text: root.scanning ? "Stop scanning" : Bt.several && Bt.adapter ? "Add device with " + Bt.adapterName(Bt.adapter) : "Add device"
        onClicked: root.scan(!root.scanning)
    }

    Section { visible: Bt.several; text: "Adapters" }

    // Click one to pair new devices with it
    Repeater {
        model: Bt.several ? Bt.adapters : []
        ListRow {
            required property var modelData
            icon: modelData.enabled ? "bluetooth" : "bluetooth-off"
            title: Bt.adapterName(modelData)
            subtitle: Bt.adapterStatus(modelData)
            active: modelData.enabled && modelData === Bt.adapter
            interactive: modelData.enabled
            onClicked: Bt.chosen = modelData.adapterId
            Toggle {
                checked: modelData.enabled
                onToggled: modelData.enabled = !modelData.enabled
            }
        }
    }
}
