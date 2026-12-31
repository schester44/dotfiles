import QtQuick

Item {
    id: btn
    property string icon
    property string label
    property real u: 1
    signal activated()

    width: 40 * u; height: 40 * u
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Keys.onReturnPressed: activated()
    Keys.onSpacePressed: activated()

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "#ffffff"
        opacity: area.pressed ? 0.22 : (area.containsMouse || btn.activeFocus) ? 0.14 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }
    Image {
        anchors.centerIn: parent
        width: 18 * btn.u; height: width
        sourceSize: Qt.size(width * 2, height * 2)
        source: "icons/" + btn.icon + ".svg"
        opacity: area.containsMouse || btn.activeFocus ? 1 : 0.7
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }
    Text {
        anchors { bottom: parent.top; bottomMargin: 6 * btn.u; horizontalCenter: parent.horizontalCenter }
        text: btn.label
        color: "#ffffff"
        font { family: root.fontFamily; pixelSize: 12 * btn.u; weight: Font.Medium }
        opacity: area.containsMouse || btn.activeFocus ? 0.8 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.activated()
    }
}
