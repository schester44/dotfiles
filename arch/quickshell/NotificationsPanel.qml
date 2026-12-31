import QtQuick
import Quickshell

PanelBody {
    id: root
    title: "Notifications"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    trailing: Row {
        spacing: 6
        TextButton { visible: Notifs.all.length > 0; text: "Clear all"; onClicked: Notifs.clear() }
    }

    Item {
        width: parent.width
        height: 40
        Label { x: 8; height: parent.height; text: "Do Not Disturb"; color: Theme.text2 }
        Toggle {
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            checked: Notifs.dnd
            onToggled: Notifs.dnd = !Notifs.dnd
        }
    }

    Label {
        visible: Notifs.all.length === 0
        width: parent.width
        height: 88
        horizontalAlignment: Text.AlignHCenter
        color: Theme.text3
        text: "You're all caught up"
    }

    ListView {
        visible: count > 0
        width: parent.width
        height: Math.min(contentHeight, 560)
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Notifs.all }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 120 } }
        displaced: Transition { NumberAnimation { property: "y"; duration: 240; easing.type: Easing.OutQuint } }
        delegate: NotifCard {
            required property var modelData
            width: ListView.view.width
            notif: modelData
            time: notif ? Notifs.ago(notif.id, clock.date > new Date() ? clock.date : new Date()) : ""
        }
    }
}
