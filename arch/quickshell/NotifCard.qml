import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

Rectangle {
    id: root

    required property var notif
    property bool popup: false
    property string time: ""
    readonly property alias hovered: hover.hovered
    readonly property var buttons: notif ? notif.actions.filter(a => a.identifier !== "default" && a.text) : []
    readonly property string iconSource: {
        if (!notif)
            return "";
        DesktopEntries.applications.values; // re-run once the app list has loaded
        // Named icons arrive as image://icon/<name>, whether or not they exist
        const named = /^image:\/\/icon\/([^?]+)/.exec(notif.image);
        if (notif.image && !named)
            return notif.image;
        const name = named ? named[1] : notif.appIcon;
        if (/^(file:|\/)/.test(name))
            return name.replace(/^\//, "file:///");
        const entry = DesktopEntries.heuristicLookup(notif.desktopEntry || notif.appName);
        return (name && Quickshell.iconPath(name, true)) || (entry?.icon && Quickshell.iconPath(entry.icon, true)) || "";
    }

    implicitHeight: column.implicitHeight + 28
    radius: popup ? 18 : 14
    color: popup ? Theme.surface : hover.hovered ? Theme.fillHover : Theme.fill
    border.width: popup ? 1 : 0
    border.color: Theme.alpha(Theme.fg, 0.1)
    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; onClicked: Notifs.activate(root.notif) }

    ClippingRectangle {
        id: icon
        x: 14
        y: 14
        width: 36
        height: 36
        radius: 10
        color: image.status === Image.Ready ? "transparent" : Theme.alpha(Theme.fg, 0.1)

        Image {
            id: image
            anchors.fill: parent
            source: root.iconSource
            sourceSize: Qt.size(72, 72)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Icon {
            anchors.centerIn: parent
            visible: image.status !== Image.Ready
            name: "bell"
            size: 16
        }
    }

    Column {
        id: column
        anchors { left: icon.right; leftMargin: 12; right: parent.right; rightMargin: 14; top: parent.top; topMargin: 14 }
        spacing: 2

        Item {
            width: parent.width
            height: 18
            Label {
                anchors { left: parent.left; right: meta.left; rightMargin: 8 }
                height: parent.height
                text: root.notif?.summary || root.notif?.appName || ""
                font.weight: Font.DemiBold
            }
            Label {
                id: meta
                anchors.right: parent.right
                height: parent.height
                opacity: hover.hovered ? 0 : 1
                text: root.time
                color: Theme.text3
                font.pixelSize: 11
            }
        }

        Label {
            width: parent.width
            visible: text !== ""
            // StyledText handles the few tags the spec allows; never load images from a body
            text: (root.notif?.body ?? "").replace(/<img[^>]*>/gi, "").replace(/\n/g, "<br>").trim()
            textFormat: Text.StyledText
            linkColor: Theme.text
            font.family: "Inter" // the variable font fakes its bold here
            wrapMode: Text.Wrap
            maximumLineCount: root.popup ? 3 : 6
            color: Theme.text2
            font.weight: Font.Normal
            lineHeight: 1.15
        }

        Item { visible: root.buttons.length > 0; width: 1; height: 8 }

        Row {
            visible: root.buttons.length > 0
            spacing: 6
            Repeater {
                model: root.buttons.slice(0, 3)
                TextButton {
                    required property var modelData
                    text: modelData.text
                    onClicked: {
                        const n = root.notif;
                        modelData.invoke();
                        if (n && !n.resident)
                            n.dismiss();
                    }
                }
            }
        }
    }

    IconButton {
        anchors { right: parent.right; rightMargin: 8; top: parent.top; topMargin: 9 }
        visible: hover.hovered
        icon: "x"
        onClicked: root.notif.dismiss()
    }
}
