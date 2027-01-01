// Title row plus a column of content.
import QtQuick

Item {
    id: root

    property string title: ""
    property string back: ""   // panel the back button returns to
    property alias trailing: trailingSlot.data
    default property alias content: column.data

    implicitHeight: column.y + column.implicitHeight + 16

    IconButton {
        visible: root.back !== ""
        x: 12
        y: 16
        icon: "left"
        onClicked: Ui.show(root.back)
    }

    Label {
        x: root.back ? 44 : 20
        height: 28
        anchors.top: parent.top
        anchors.topMargin: 16
        text: root.title
        font.pixelSize: 16
        font.weight: Font.DemiBold
        font.letterSpacing: -0.2
    }

    Item {
        id: trailingSlot
        anchors { right: parent.right; rightMargin: 20; top: parent.top; topMargin: 16 }
        width: childrenRect.width
        height: 28
    }

    Column {
        id: column
        x: 12
        y: 56
        width: parent.width - 24
        spacing: 2
    }
}
