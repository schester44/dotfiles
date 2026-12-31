import QtQuick

Rectangle {
    id: root

    property string icon: ""
    signal clicked

    implicitWidth: 28
    implicitHeight: 28
    radius: 9
    color: area.containsMouse ? Theme.fillHover : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    Icon { anchors.centerIn: parent; name: root.icon; size: 15; color: Theme.text2 }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
