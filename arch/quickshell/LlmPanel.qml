import QtQuick

PanelBody {
    id: root
    title: "Local Model"

    readonly property bool up: Llm.state !== "offline"

    function tokens(n) {
        return n >= 1000 ? Math.round(n / 1000) + "K" : String(n);
    }

    trailing: Toggle {
        y: 2
        checked: root.up && !Llm.paused
        onToggled: Llm.toggle()
    }

    ListRow {
        interactive: false
        icon: "bot"
        active: Llm.state === "working" || Llm.state === "ready"
        title: "Qwen4 35B"
        subtitle: Llm.status
    }

    component Stat: Item {
        property string name
        property string value
        width: parent.width
        height: 28
        Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: parent.name; color: Theme.text2 }
        Label { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: parent.value }
    }

    Stat {
        visible: root.up
        name: "Requests"
        value: Llm.pending === 0 ? "None" : Llm.slot ? Llm.slot.active + " active, " + Llm.slot.queued + " waiting" : String(Llm.pending)
    }
    Stat {
        visible: root.up && Llm.pending > 0 && Llm.slot !== null
        name: "Context"
        value: Llm.slot ? root.tokens(Llm.slot.n_prompt_tokens + Llm.slot.next_token[0].n_decoded) + " of " + root.tokens(Llm.slot.n_ctx) : ""
    }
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
        primary: !root.up || Llm.paused
        text: !root.up ? "Start" : Llm.paused ? "Resume" : "Pause"
        onClicked: Llm.toggle()
    }

    Item { visible: more.visible; width: 1; height: 4 }

    Row {
        id: more
        visible: root.up && (Llm.health?.loaded || Llm.pending > 0)
        width: parent.width
        spacing: 6

        TextButton {
            visible: Llm.state === "ready"
            width: parent.width
            height: 36
            radius: 12
            text: "Free GPU memory"
            onClicked: Llm.unload()
        }
        TextButton {
            visible: Llm.pending > 0
            width: parent.width
            height: 36
            radius: 12
            text: "Stop now"
            onClicked: Llm.restart()
        }
    }
}
