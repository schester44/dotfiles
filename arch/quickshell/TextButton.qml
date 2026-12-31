import QtQuick

Rectangle {
    id: root

    property string text: ""
    property bool primary: false
    signal clicked

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 28
    radius: 9
    color: primary ? Theme.alpha(Theme.fg, area.containsMouse ? 1 : 0.92) : area.containsMouse ? Theme.alpha(Theme.fg, 0.14) : Theme.alpha(Theme.fg, 0.08)
    Behavior on color { ColorAnimation { duration: 120 } }

    Label { id: label; anchors.centerIn: parent; text: root.text; font.pixelSize: 12; color: root.primary ? Theme.ink : Theme.text }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
