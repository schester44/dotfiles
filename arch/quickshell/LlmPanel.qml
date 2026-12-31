import QtQuick

PanelBody {
    title: "Local Models"

    trailing: Toggle {
        y: 2
        checked: !Llm.dimmed
        onToggled: Llm.toggle()
    }

    Label {
        visible: Llm.dimmed
        width: parent.width
        height: 48
        horizontalAlignment: Text.AlignHCenter
        color: Theme.text2
        text: Llm.online ? "Paused, requests are refused" : "Not running"
    }

    // Click one to load it
    Repeater {
        model: Llm.dimmed ? [] : Llm.models
        ListRow {
            required property var modelData
            icon: "bot"
            title: modelData.name || modelData.id
            subtitle: Llm.status(modelData)
            active: modelData.state === "ready"
            interactive: modelData.state === "stopped"
            onClicked: Llm.load(modelData.id)
        }
    }

    component Stat: Item {
        property string name
        property string value
        width: parent.width
        height: 28
        Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: parent.name; color: Theme.text2 }
        Label { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: parent.value }
    }

    Item { width: 1; height: 4 }
    Stat { visible: !Llm.dimmed; name: "Requests"; value: Llm.pending || "None" }
    Stat {
        visible: Llm.vramTotal > 0
        name: "GPU memory"
        value: (Llm.vramUsed / 1024).toFixed(1) + " of " + (Llm.vramTotal / 1024).toFixed(0) + " GB"
    }
    Item { width: 1; height: 8 }

    TextButton {
        width: parent.width
        height: 36
        radius: 12
        primary: Llm.dimmed
        text: !Llm.online ? "Start" : Llm.paused ? "Resume" : "Pause"
        onClicked: Llm.toggle()
    }
    Item { visible: free.visible; width: 1; height: 4 }
    TextButton {
        id: free
        visible: !Llm.dimmed && (Llm.current !== null || Llm.pending > 0)
        width: parent.width
        height: 36
        radius: 12
        text: Llm.pending > 0 ? "Stop now" : "Free GPU memory"
        onClicked: Llm.unload()
    }
}
