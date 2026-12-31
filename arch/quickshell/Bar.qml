import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Quickshell.Wayland

PanelWindow {
    id: bar

    required property var modelData
    readonly property string screenName: modelData.name

    screen: modelData
    color: "transparent"
    implicitHeight: Theme.barHeight
    anchors { top: true; left: true; right: true }
    WlrLayershell.namespace: "shell-bar"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Workspaces, each with a glyph per open window
    Rectangle {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.pillHeight
        width: spaces.implicitWidth + 6
        radius: Theme.pillRadius
        color: Theme.pill
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }

        Row {
            id: spaces
            x: 3
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: Hyprland.workspaces.values.filter(w => w.id > 0 && (!w.monitor || w.monitor.name === bar.screenName))

                Rectangle {
                    id: space
                    required property var modelData
                    readonly property var apps: modelData.toplevels.values.map(t => AppIcons.glyph(t.wayland?.appId || t.lastIpcObject.class))
                    readonly property color ink: modelData.urgent ? Theme.danger : modelData.active ? Theme.fg : Theme.alpha(Theme.fg, 0.7)
                    width: spaceRow.implicitWidth + 20
                    height: 22
                    radius: 10
                    color: modelData.active ? Theme.pillActive : spaceArea.containsMouse ? Theme.pill : "transparent"
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
                    Behavior on color { ColorAnimation { duration: 160 } }

                    Row {
                        id: spaceRow
                        anchors.centerIn: parent
                        spacing: 7

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: space.modelData.name
                            color: space.ink
                            font.family: Theme.mono
                            font.weight: Font.Bold
                        }
                        Label {
                            visible: space.apps.length === 0
                            anchors.verticalCenter: parent.verticalCenter
                            text: "—"
                            color: space.ink
                            font.family: Theme.mono
                        }
                        Repeater {
                            model: space.apps
                            Label {
                                required property string modelData
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData
                                color: space.ink
                                font.family: AppIcons.font
                                font.pixelSize: 14
                                font.weight: Font.Normal
                            }
                        }
                    }

                    MouseArea {
                        id: spaceArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: space.modelData.activate()
                    }
                }
            }
        }
    }

    component BarText: Label {
        color: Theme.fg
        font.family: Theme.mono
        font.weight: Font.Bold
    }

    Row {
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 6

        // Tray icons: left click opens the app, right click its menu
        Rectangle {
            visible: tray.count > 0
            width: trayRow.implicitWidth + 6
            height: Theme.pillHeight
            radius: Theme.pillRadius
            color: Theme.pill

            Row {
                id: trayRow
                x: 3
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    id: tray
                    model: SystemTray.items

                    Rectangle {
                        id: trayIcon
                        required property var modelData
                        width: 30
                        height: 22
                        radius: 10
                        color: Ui.panel === "tray" && Ui.trayItem === modelData ? Theme.pillActive : trayArea.containsMouse ? Theme.pill : "transparent"
                        Behavior on color { ColorAnimation { duration: 140 } }

                        IconImage { anchors.centerIn: parent; implicitSize: 16; source: trayIcon.modelData.icon }
                        MouseArea {
                            id: trayArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: e => {
                                const item = trayIcon.modelData;
                                if (e.button === Qt.MiddleButton)
                                    item.secondaryActivate();
                                else if (item.hasMenu && (e.button === Qt.RightButton || item.onlyMenu))
                                    Ui.toggleTray(item, bar.screenName, trayIcon);
                                else if (e.button === Qt.LeftButton)
                                    item.activate();
                            }
                        }
                    }
                }
            }
        }

        // System controls share one pill
        Rectangle {
            width: system.implicitWidth + 6
            height: Theme.pillHeight
            radius: Theme.pillRadius
            color: Theme.pill

            Row {
                id: system
                x: 3
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Pill {
                    panel: "llm"
                    screenName: bar.screenName
                    grouped: true
                    visible: Llm.installed
                    onMiddleClicked: Llm.toggle()
                    Icon {
                        name: "bot"
                        size: 15
                        color: Theme.fg
                        opacity: Llm.state === "offline" || Llm.paused ? 0.5 : 1
                        stroke: 2.4
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle { visible: Llm.pending > 0; x: 10; y: -1; width: 7; height: 7; radius: 4; color: Theme.accent }
                    }
                }
                Pill {
                    panel: "night"
                    screenName: bar.screenName
                    grouped: true
                    visible: Night.available
                    onMiddleClicked: Night.setOn(!Night.on)
                    Icon { name: "moon"; size: 15; color: Theme.fg; opacity: Night.on ? 1 : 0.5; stroke: 2.4; anchors.verticalCenter: parent.verticalCenter }
                }
                Pill {
                    panel: "network"
                    screenName: bar.screenName
                    grouped: true
                    Icon { name: Net.icon; size: 15; color: Theme.fg; stroke: 2.4; anchors.verticalCenter: parent.verticalCenter }
                }
                Pill {
                    panel: "bluetooth"
                    screenName: bar.screenName
                    grouped: true
                    Icon { name: Bt.enabled ? "bluetooth" : "bluetooth-off"; size: 15; color: Theme.fg; stroke: 2.4; anchors.verticalCenter: parent.verticalCenter }
                    BarText { visible: Bt.connected.length > 0; text: Bt.connected.length; anchors.verticalCenter: parent.verticalCenter }
                }
                Pill {
                    panel: "sound"
                    screenName: bar.screenName
                    grouped: true
                    onMiddleClicked: Audio.toggleMute(Audio.sink)
                    onScrolled: s => Audio.step(s)
                    Icon { name: Audio.icon; size: 15; color: Theme.fg; stroke: 2.4; anchors.verticalCenter: parent.verticalCenter }
                    BarText { text: Math.round(Audio.volume * 100) + "%"; opacity: Audio.muted ? 0.5 : 1; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }

        Pill {
            panel: "calendar"
            screenName: bar.screenName
            BarText { text: Qt.formatDateTime(clock.date, "ddd MMM d"); anchors.verticalCenter: parent.verticalCenter }
            BarText { text: Qt.formatDateTime(clock.date, "HH:mm"); anchors.verticalCenter: parent.verticalCenter }
        }

        Pill {
            panel: "notifications"
            screenName: bar.screenName
            onMiddleClicked: Notifs.dnd = !Notifs.dnd
            Icon {
                name: Notifs.dnd ? "bell-off" : "bell"
                size: 15
                color: Theme.fg
                stroke: 2.4
                anchors.verticalCenter: parent.verticalCenter
                Rectangle { visible: Notifs.unread > 0; x: 10; y: -1; width: 7; height: 7; radius: 4; color: Theme.accent }
            }
        }
    }
}
