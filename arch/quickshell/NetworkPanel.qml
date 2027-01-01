import QtQuick
import Quickshell
import Quickshell.Networking

PanelBody {
    id: root
    title: "Network"
    back: "control"

    property var asking: null   // network waiting for a password
    property string failed: ""  // name of the network that didn't connect

    // Scan only while the panel is open
    Binding {
        target: Net.wifi
        property: "scannerEnabled"
        value: true
        when: Net.wifi !== null && Networking.wifiEnabled
    }
    Component.onDestruction: {
        if (Net.wifi)
            Net.wifi.scannerEnabled = false;
    }

    function choose(n) {
        failed = "";
        if (n.connected)
            n.disconnect();
        else if (n.known || Net.isOpen(n))
            n.connect();
        else
            asking = asking === n ? null : n;
    }

    Repeater {
        model: Net.wired
        ListRow {
            required property var modelData
            interactive: false
            icon: "ethernet"
            title: "Ethernet"
            subtitle: modelData.connected ? "Connected · " + Net.speed(modelData.linkSpeed) : modelData.hasLink ? "Not connected" : "Cable unplugged"
            active: modelData.connected
        }
    }

    Item {
        visible: Net.wifi !== null
        width: parent.width
        height: 44
        Section { text: "Wi-Fi"; height: 44; topPadding: 0 }
        Toggle {
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            checked: Networking.wifiEnabled
            onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
        }
    }

    Label {
        visible: Net.wifi !== null && Net.networks.length === 0
        width: parent.width
        height: 64
        horizontalAlignment: Text.AlignHCenter
        color: Theme.text2
        text: Networking.wifiEnabled ? "Looking for networks…" : "Wi-Fi is off"
    }

    ListView {
        visible: Networking.wifiEnabled && count > 0
        width: parent.width
        height: Math.min(contentHeight, 320)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // Keyed on the objects, so signal updates don't rebuild the rows (and the password field)
        model: ScriptModel { values: Net.networks }

        delegate: Column {
            id: entry
            required property var modelData
            readonly property bool asking: root.asking === modelData
            width: ListView.view.width

            Connections {
                target: entry.modelData
                function onConnectionFailed(reason) {
                    root.failed = entry.modelData.name;
                    if (!Net.isOpen(entry.modelData))
                        root.asking = entry.modelData;
                }
            }

            ListRow {
                height: 48
                icon: Net.signalIcon(entry.modelData)
                title: entry.modelData.name
                subtitle: root.failed === entry.modelData.name ? "Couldn't connect. Check the password"
                    : entry.modelData.stateChanging ? "Connecting…"
                    : entry.modelData.connected ? "Connected"
                    : entry.modelData.known ? "Saved" : ""
                active: entry.modelData.connected
                onClicked: root.choose(entry.modelData)
                Icon { visible: !Net.isOpen(entry.modelData); name: "lock"; size: 13; color: Theme.text3 }
            }

            Item {
                width: parent.width
                height: entry.asking ? 48 : 0
                visible: height > 0
                clip: true
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }

                function submit() {
                    if (field.text.length < 8)
                        return;
                    root.failed = "";
                    entry.modelData.connectWithPsk(field.text);
                    field.text = "";
                    root.asking = null;
                }

                Rectangle {
                    x: 8
                    y: 4
                    width: parent.width - 16
                    height: 38
                    radius: 11
                    color: Theme.fill
                    border.width: 1
                    border.color: field.activeFocus ? Theme.alpha(Theme.fg, 0.3) : Theme.line

                    TextInput {
                        id: field
                        anchors { left: parent.left; leftMargin: 12; right: join.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        color: Theme.text
                        font.family: Theme.sans
                        font.pixelSize: 13
                        echoMode: TextInput.Password
                        clip: true
                        focus: entry.asking
                        onAccepted: parent.parent.submit()
                        Connections {
                            target: entry
                            function onAskingChanged() { if (entry.asking) field.forceActiveFocus(); }
                        }
                        Label { visible: !field.text; text: "Password"; color: Theme.text3 }
                    }
                    TextButton {
                        id: join
                        anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
                        text: "Join"
                        primary: true
                        opacity: field.text.length >= 8 ? 1 : 0.4
                        onClicked: parent.parent.submit()
                    }
                }
            }
        }
    }
}
