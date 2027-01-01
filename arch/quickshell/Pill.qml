// A bar item that opens a panel: its own pill, or a segment inside a shared one (grouped).
import QtQuick

Rectangle {
    id: root

    required property string panel
    required property string screenName
    property bool grouped: false
    default property alias content: row.data
    readonly property bool open: (Ui.panel === panel || Ui.inside[Ui.panel] === panel) && Ui.screen === screenName

    signal middleClicked
    signal scrolled(real steps)

    implicitWidth: row.implicitWidth + (grouped ? 18 : 24)
    implicitHeight: grouped ? 22 : Theme.pillHeight
    radius: grouped ? 10 : Theme.pillRadius
    color: open ? Theme.pillActive : area.containsMouse ? (grouped ? Theme.pill : Theme.pillHover) : grouped ? "transparent" : Theme.pill
    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on implicitWidth { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }

    Component.onCompleted: Ui.register(screenName, panel, root)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: e => e.button === Qt.MiddleButton ? root.middleClicked() : Ui.toggle(root.panel, root.screenName)
        onWheel: w => root.scrolled(w.angleDelta.y / 120)
    }
}
