import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire

PanelBody {
    id: root
    title: "Sound"

    VolumeSlider {
        width: parent.width
        value: Audio.volume
        muted: Audio.muted
        icon: Audio.icon
        onMoved: v => Audio.setVolume(Audio.sink, v)
        onIconClicked: Audio.toggleMute(Audio.sink)
    }

    Section { text: "Output" }

    Repeater {
        model: Audio.sinks
        ListRow {
            required property var modelData
            height: 48
            icon: Audio.deviceIcon(modelData)
            title: Audio.label(modelData)
            active: modelData === Audio.sink
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
            Icon { visible: parent.parent.active; name: "check"; size: 16; color: Theme.text }
        }
    }

    Section { visible: Audio.sources.length > 0; text: "Input" }

    VolumeSlider {
        visible: Audio.source !== null
        width: parent.width
        value: Audio.source?.audio?.volume ?? 0
        muted: Audio.source?.audio?.muted ?? true
        icon: muted ? "mic-off" : "mic"
        onMoved: v => Audio.setVolume(Audio.source, v)
        onIconClicked: Audio.toggleMute(Audio.source)
    }

    Repeater {
        model: Audio.sources.length > 1 ? Audio.sources : []
        ListRow {
            required property var modelData
            height: 48
            icon: "mic"
            title: Audio.label(modelData)
            active: modelData === Audio.source
            onClicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }

    Section { visible: Audio.apps.length > 0; text: "Apps" }

    Repeater {
        model: Audio.apps
        Item {
            id: app
            required property var modelData
            readonly property var props: modelData.properties ?? {}
            readonly property string appName: props["application.name"] || modelData.name
            width: parent.width
            height: 54

            IconImage {
                id: appIcon
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 30
                source: {
                    const p = app.props;
                    DesktopEntries.applications.values; // re-run once the app list has loaded
                    const e = DesktopEntries.heuristicLookup(p["application.process.binary"] || app.appName);
                    const name = e?.icon || p["application.icon-name"];
                    return name ? Quickshell.iconPath(name, true) : "";
                }
            }

            Rectangle {
                visible: !appIcon.source.toString()
                anchors.fill: appIcon
                radius: 9
                color: Theme.alpha(Theme.fg, 0.1)
                Icon { anchors.centerIn: parent; name: "volume-1"; size: 15 }
            }

            Label {
                anchors { left: appIcon.right; leftMargin: 14; right: parent.right; rightMargin: 50; top: parent.top; topMargin: 7 }
                text: app.appName
            }
            Label {
                anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 7 }
                text: Math.round((app.modelData.audio?.volume ?? 0) * 100) + "%"
                color: Theme.text2
                font.pixelSize: 12
            }
            VolumeSlider {
                large: false
                anchors { left: appIcon.right; leftMargin: 14; right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 5 }
                value: app.modelData.audio?.volume ?? 0
                muted: app.modelData.audio?.muted ?? false
                onMoved: v => Audio.setVolume(app.modelData, v)
            }
        }
    }
}
