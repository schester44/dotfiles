import QtQuick

Rectangle {
    id: root

    property bool checked: false
    signal toggled

    width: 40
    height: 24
    radius: 12
    color: checked ? Theme.accent : Theme.alpha(Theme.fg, 0.16)
    Behavior on color { ColorAnimation { duration: 180 } }

    Rectangle {
        y: 2
        x: root.checked ? 18 : 2
        width: 20
        height: 20
        radius: 10
        color: "white"
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
