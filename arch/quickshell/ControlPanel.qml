// Buttons for the panels that share the control center's bar item (Ui.inside).
import QtQuick

PanelBody {
    id: root
    title: "Control Center"

    component Tile: Rectangle {
        id: tile

        required property string panel
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        signal middleClicked

        width: (tiles.width - tiles.spacing * (tiles.visibleChildren.length - 1)) / tiles.visibleChildren.length
        height: 104
        radius: 14
        color: area.containsMouse ? Theme.fillHover : Theme.fill
        Behavior on color { ColorAnimation { duration: 120 } }

        Rectangle {
            id: badge
            anchors { top: parent.top; topMargin: 12; horizontalCenter: parent.horizontalCenter }
            width: 36
            height: 36
            radius: 18
            color: tile.active ? Theme.fg : Theme.alpha(Theme.fg, 0.1)
            Behavior on color { ColorAnimation { duration: 180 } }
            Icon { anchors.centerIn: parent; name: tile.icon; size: 17; color: tile.active ? Theme.ink : Theme.text }
        }
        Column {
            anchors { top: badge.bottom; topMargin: 8; left: parent.left; right: parent.right; margins: 6 }
            spacing: 1
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: tile.title }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: tile.subtitle; color: Theme.text2; font.pixelSize: 12; font.weight: Font.Normal }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: e => e.button === Qt.MiddleButton ? tile.middleClicked() : Ui.show(tile.panel)
        }
    }

    Row {
        id: tiles
        width: parent.width
        spacing: 8

        Tile {
            panel: "network"
            icon: Net.icon
            title: "Network"
            subtitle: Net.wired.some(d => d.connected) ? "Ethernet" : Net.current?.name ?? "Not connected"
            active: Net.icon !== "wifi-off"
        }
        Tile {
            panel: "bluetooth"
            icon: Bt.enabled ? "bluetooth" : "bluetooth-off"
            title: "Bluetooth"
            subtitle: !Bt.enabled ? "Off" : Bt.connected.length > 0 ? Bt.connected.length + " connected" : "On"
            active: Bt.enabled
        }
        Tile {
            panel: "night"
            visible: Night.available
            icon: "moon"
            title: "Night Light"
            subtitle: Night.on ? Night.kelvin + "K" : "Off"
            active: Night.on
            onMiddleClicked: Night.setOn(!Night.on)
        }
    }
}
