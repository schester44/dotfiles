import QtQuick
import Quickshell

Item {
    id: root

    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property date today: clock.date
    property int offset: 0
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    // Weeks start on Sunday
    readonly property date first: new Date(month.getFullYear(), month.getMonth(), 1 - month.getDay())

    implicitHeight: grid.y + grid.height + 16

    Label {
        x: 20
        y: 18
        text: Qt.formatDateTime(root.today, "HH:mm")
        font.family: "Inter Display"
        font.pixelSize: 40
        font.weight: Font.DemiBold
        font.letterSpacing: -1.2
    }
    Label {
        x: 21
        y: 68
        text: Qt.formatDateTime(root.today, "dddd, MMMM d")
        color: Theme.text2
    }

    Rectangle { x: 20; y: 102; width: parent.width - 40; height: 1; color: Theme.line }

    Label {
        x: 20
        y: 116
        height: 28
        text: Qt.formatDateTime(root.month, "MMMM yyyy")
        font.weight: Font.DemiBold
    }
    Row {
        anchors { right: parent.right; rightMargin: 14 }
        y: 116
        TextButton { visible: root.offset !== 0; text: "Today"; onClicked: root.offset = 0 }
        IconButton { icon: "left"; onClicked: root.offset-- }
        IconButton { icon: "right"; onClicked: root.offset++ }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse
        onWheel: e => root.offset += e.angleDelta.y > 0 ? -1 : 1
    }

    Grid {
        id: grid
        x: 12
        y: 152
        columns: 7
        readonly property real cell: (root.width - 24) / 7

        Repeater {
            model: ["S", "M", "T", "W", "T", "F", "S"]
            Label {
                required property string modelData
                width: grid.cell
                height: 28
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: Theme.text3
                font.pixelSize: 11
            }
        }

        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property date date: new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index)
                readonly property bool isToday: date.toDateString() === root.today.toDateString()
                width: grid.cell
                height: 36

                Rectangle {
                    anchors.centerIn: parent
                    width: 32
                    height: 32
                    radius: 16
                    color: Theme.fg
                    visible: day.isToday
                }
                Label {
                    anchors.centerIn: parent
                    text: day.date.getDate()
                    color: day.isToday ? Theme.ink : day.date.getMonth() === root.month.getMonth() ? Theme.text : Theme.text3
                    font.weight: day.isToday ? Font.DemiBold : Font.Medium
                }
            }
        }
    }
}
