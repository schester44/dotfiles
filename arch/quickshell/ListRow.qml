import QtQuick

Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool interactive: true
    property alias hovered: area.containsMouse
    default property alias trailing: slot.data
    signal clicked

    width: parent ? parent.width : 0
    height: 52
    radius: 12
    color: interactive && area.containsMouse ? Theme.fill : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    Rectangle {
        id: badge
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 17
        color: root.active ? Theme.fg : Theme.alpha(Theme.fg, 0.1)
        Behavior on color { ColorAnimation { duration: 180 } }
        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 16
            color: root.active ? Theme.ink : Theme.text
        }
    }

    Column {
        anchors { left: badge.right; leftMargin: 12; right: slot.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        Label { width: parent.width; text: root.title }
        Label { width: parent.width; visible: text !== ""; text: root.subtitle; color: Theme.text2; font.pixelSize: 12; font.weight: Font.Normal }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Row {
        id: slot
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 8
    }
}
