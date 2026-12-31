// The whole bar is the slider; the fill is the level.
import QtQuick

Item {
    id: root

    property real value: 0
    property bool muted: false
    property string icon: ""
    property string caption: Math.round(value * 100) + "%"
    property bool large: true
    signal moved(real v)
    signal iconClicked

    implicitHeight: large ? 44 : 20

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.large ? 44 : 6
        radius: root.large ? 13 : 3
        color: Theme.alpha(Theme.fg, 0.1)

        Rectangle {
            id: fill
            readonly property real floor: root.large ? 44 : 6
            width: floor + (track.width - floor) * Math.min(1, root.value)
            height: parent.height
            radius: parent.radius
            color: Theme.fg
            opacity: root.muted ? 0.3 : 0.95
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }

        Label {
            visible: root.large
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            text: root.caption
            color: fill.width > track.width - 50 && !root.muted ? Theme.ink : Theme.text2
        }
    }

    // Small sliders show a knob on hover
    Rectangle {
        visible: !root.large
        x: fill.width - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: "white"
        scale: drag.containsMouse || drag.pressed ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function apply(x) {
            root.moved(Math.max(0, Math.min(1, (x - fill.floor / 2) / (width - fill.floor))));
        }
        onPressed: e => apply(e.x)
        onPositionChanged: e => { if (pressed) apply(e.x); }
        onWheel: w => root.moved(root.value + w.angleDelta.y / 120 * 0.02)
    }

    Item {
        visible: root.large
        width: 44
        height: 44
        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 18
            color: root.muted ? Theme.text : Theme.ink
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }
}
