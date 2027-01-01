// One card per screen that every panel shares: switching panels slides and
// resizes the card while the contents crossfade.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: host

    required property var modelData
    readonly property string screenName: modelData.name
    readonly property bool open: Ui.panel !== "" && Ui.screen === screenName
    // Keeps the last panel in place while the card fades out
    property string shown: ""
    property real pillX: 0

    screen: modelData
    visible: open || card.opacity > 0.01
    color: "transparent"
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "shell-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function sync() {
        if (!open)
            return;
        // Slide only when switching between panels. On a fresh open the window has
        // no width yet, so gliding would sweep the card in from the left edge.
        card.glide = card.opacity > 0.01;
        shown = Ui.panel;
        pillX = Ui.pillCenter(screenName, shown);
        if (!card.glide)
            settle.restart();
    }

    onVisibleChanged: {
        if (!visible) {
            settle.stop();
            card.glide = false;
            shown = "";
        }
    }

    // Once dropped in, animate later height changes (e.g. a Wi-Fi scan)
    Timer { id: settle; interval: 350; onTriggered: card.glide = true }

    onOpenChanged: sync()
    Connections {
        target: Ui
        function onPanelChanged() { host.sync(); }
        function onTrayItemChanged() { host.sync(); }
    }

    // Click away to close, or straight onto another pill to switch
    MouseArea {
        anchors.fill: parent
        onPressed: e => {
            const name = Ui.pillAt(host.screenName, e.x, e.y);
            if (name)
                Ui.toggle(name, host.screenName);
            else
                Ui.close();
        }
    }

    Item {
        id: card

        property bool glide: false
        readonly property Item current: {
            for (let i = 0; i < pages.count; i++) {
                const p = pages.itemAt(i);
                if (p && p.name === host.shown)
                    return p;
            }
            return null;
        }

        width: ({ tray: 250, notifications: 400 })[host.shown] ?? 340
        height: current ? current.implicitHeight : 100
        x: Math.round(Math.max(10, Math.min(host.width - width - 10, host.pillX - width / 2)))
        y: Theme.barHeight + 2

        opacity: host.open ? 1 : 0
        scale: host.open ? 1 : 0.97
        transformOrigin: Item.Top
        transform: Translate {
            y: host.open ? 0 : -28
            Behavior on y { NumberAnimation { duration: host.open ? 320 : 160; easing.type: Easing.OutQuint } }
        }

        Behavior on opacity { NumberAnimation { duration: host.open ? 160 : 120; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: host.open ? 320 : 160; easing.type: Easing.OutQuint } }
        Behavior on x { enabled: card.glide; NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
        Behavior on width { enabled: card.glide; NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
        Behavior on height { enabled: card.glide; NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }

        focus: true
        Keys.onEscapePressed: Ui.close()

        RectangularShadow {
            anchors.fill: parent
            radius: 20
            blur: 48
            spread: -4
            offset.y: 16
            color: Qt.rgba(0, 0, 0, 0.5)
        }

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: Theme.surface
            border.width: 1
            border.color: Theme.alpha(Theme.fg, 0.1)
        }

        // Swallow clicks so they don't close the panel
        MouseArea { anchors.fill: parent }

        Item {
            anchors.fill: parent
            anchors.margins: 1
            clip: true

            Repeater {
                id: pages
                model: Ui.panels

                Loader {
                    id: page
                    required property string modelData
                    readonly property string name: modelData
                    readonly property bool isCurrent: host.shown === name

                    width: parent.width
                    active: host.visible && isCurrent
                    opacity: fade
                    enabled: isCurrent
                    source: ({
                        control: "ControlPanel.qml",
                        sound: "SoundPanel.qml",
                        bluetooth: "BluetoothPanel.qml",
                        network: "NetworkPanel.qml",
                        night: "NightPanel.qml",
                        llm: "LlmPanel.qml",
                        notifications: "NotificationsPanel.qml",
                        tray: "TrayPanel.qml",
                        calendar: "CalendarPanel.qml"
                    })[name]
                    // When switching, old content goes at once and new content fades in,
                    // so their text never overlaps
                    property real fade: 1
                    onIsCurrentChanged: {
                        if (isCurrent && card.glide)
                            fadeIn.restart();
                    }
                    NumberAnimation { id: fadeIn; target: page; property: "fade"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                }
            }
        }
    }
}
