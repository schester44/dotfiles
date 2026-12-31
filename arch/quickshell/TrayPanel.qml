// Right-click menu of a tray icon, drawn in our style.
import QtQuick
import Quickshell

Item {
    id: root

    property var stack: []   // submenus opened so far
    implicitHeight: column.implicitHeight + 16

    // One opener per level: closing a parent menu would empty its submenus
    Instantiator {
        id: levels
        model: ScriptModel { values: Ui.trayItem?.menu ? [Ui.trayItem.menu, ...root.stack] : [] }
        QsMenuOpener {
            required property var modelData
            menu: modelData
        }
    }
    Connections {
        target: Ui
        function onTrayItemChanged() { root.stack = []; }
    }

    component Entry: Rectangle {
        id: entry
        property string text: ""
        property string lead: ""
        property bool more: false
        property bool usable: true
        signal clicked
        width: parent ? parent.width : 0
        height: 34
        radius: 9
        color: usable && area.containsMouse ? Theme.fillHover : "transparent"
        Icon { visible: entry.lead !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter; name: entry.lead; size: 14 }
        Label {
            anchors { left: parent.left; leftMargin: entry.lead ? 32 : 12; right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter }
            text: entry.text
            color: entry.usable ? Theme.text : Theme.text3
        }
        Icon { visible: entry.more; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } name: "right"; size: 13; color: Theme.text3 }
        MouseArea { id: area; anchors.fill: parent; enabled: entry.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.clicked() }
    }

    Column {
        id: column
        x: 8
        y: 8
        width: parent.width - 16

        Entry {
            visible: root.stack.length > 0
            lead: "left"
            text: root.stack.length ? root.stack[root.stack.length - 1].text.replace(/_(?=\S)/g, "") : ""
            onClicked: root.stack = root.stack.slice(0, -1)
        }

        Repeater {
            model: levels.count > 0 ? levels.objectAt(levels.count - 1)?.children ?? null : null
            Item {
                id: row
                required property var modelData
                width: column.width
                height: modelData.isSeparator ? 9 : 34
                Rectangle { visible: row.modelData.isSeparator; x: 10; y: 4; width: parent.width - 20; height: 1; color: Theme.line }
                Entry {
                    visible: !row.modelData.isSeparator
                    text: row.modelData.text.replace(/_(?=\S)/g, "")
                    lead: row.modelData.checkState === Qt.Checked ? "check" : ""
                    more: row.modelData.hasChildren
                    usable: row.modelData.enabled
                    onClicked: {
                        if (row.modelData.hasChildren) {
                            root.stack = [...root.stack, row.modelData];
                        } else {
                            row.modelData.triggered();
                            Ui.close();
                        }
                    }
                }
            }
        }
    }
}
