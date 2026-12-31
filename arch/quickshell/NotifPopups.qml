// Cards that drop in under the bar, top right of the focused screen. On the
// "top" layer, so a fullscreen window covers them.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Wayland

PanelWindow {
    id: win

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: Notifs.popups.length > 0 || linger.running
    color: "transparent"
    anchors { top: true; right: true }
    implicitWidth: 420
    implicitHeight: Math.min(900, screen.height - 100)
    WlrLayershell.namespace: "shell-notifications"
    WlrLayershell.layer: WlrLayer.Top
    mask: Region { item: hit }

    // Stay mapped while the last card animates out
    Timer { id: linger; interval: 300 }
    Connections {
        target: Notifs
        function onPopupsChanged() { if (Notifs.popups.length === 0) linger.restart(); }
    }

    Item { id: hit; x: list.x; y: list.y; width: list.width; height: list.contentHeight }

    ListView {
        id: list
        anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 2 }
        width: 370
        height: parent.height
        spacing: 8
        interactive: false
        model: ScriptModel { values: Notifs.popups }

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { property: "y"; from: -40; duration: 340; easing.type: Easing.OutQuint }
        }
        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: 140 }
            NumberAnimation { property: "x"; to: 40; duration: 180; easing.type: Easing.InCubic }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: 340; easing.type: Easing.OutQuint }
            NumberAnimation { property: "opacity"; to: 1; duration: 100 }
        }

        delegate: Item {
            id: slot
            required property var modelData
            width: list.width
            height: card.height

            RectangularShadow {
                anchors.fill: card
                radius: card.radius
                blur: 28
                spread: -4
                offset.y: 8
                color: Qt.rgba(0, 0, 0, 0.45)
            }
            NotifCard {
                id: card
                width: parent.width
                height: implicitHeight
                popup: true
                notif: slot.modelData
            }
            Timer {
                // Critical ones wait for you; pointing at a card pauses it
                running: slot.modelData && slot.modelData.urgency !== NotificationUrgency.Critical && !card.hovered
                interval: 6000
                onTriggered: Notifs.timedOut(slot.modelData)
            }
        }
    }
}
