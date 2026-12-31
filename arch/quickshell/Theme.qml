pragma Singleton
// Colors come from ~/.dotfiles/colors/theme.json, reloaded when it changes.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var palette: ({})

    readonly property color fg: palette.white ?? "#ffffff"
    readonly property color ink: palette.black ?? "#0a0a0c"
    readonly property color surface: palette.bg?.dark ?? "#181818"
    readonly property color accent: palette.green?.glow ?? "#4bdd9c"
    readonly property color danger: palette.red?.base ?? "#ff6b6b"

    // Text, from strongest to faintest
    readonly property color text: alpha(fg, 0.95)
    readonly property color text2: alpha(fg, 0.55)
    readonly property color text3: alpha(fg, 0.32)
    // Fills and lines
    readonly property color fill: alpha(fg, 0.06)
    readonly property color fillHover: alpha(fg, 0.1)
    readonly property color line: alpha(fg, 0.08)

    // Bar: same as sketchybar's "float" style
    readonly property int barHeight: 40
    readonly property int pillHeight: 28
    readonly property int pillRadius: 12
    readonly property color pill: alpha(fg, 0.125)
    readonly property color pillHover: alpha(fg, 0.2)
    readonly property color pillActive: alpha(fg, 0.25)

    readonly property string sans: "Inter Variable"
    readonly property string mono: "JetBrainsMono Nerd Font"

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    FileView {
        path: Quickshell.env("HOME") + "/.dotfiles/colors/theme.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.palette = JSON.parse(text()).palette;
            } catch (e) {
                console.warn("theme.json:", e);
            }
        }
    }
}
