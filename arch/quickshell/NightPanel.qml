import QtQuick

PanelBody {
    title: "Night Light"
    back: "control"

    trailing: Toggle {
        y: 2
        checked: Night.on
        onToggled: Night.setOn(!Night.on)
    }

    VolumeSlider {
        width: parent.width
        value: Night.warmth
        muted: !Night.on
        icon: "moon"
        caption: Night.on ? Night.kelvin + "K" : "Off"
        onMoved: v => Night.setWarmth(v)
        onIconClicked: Night.setOn(!Night.on)
    }

    Section { text: "On from 8 PM to 7 AM"; height: 34 }
}
