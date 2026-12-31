import QtQuick
import QtQuick.Window

Window {
    id: win
    visible: true; visibility: shotArg > 0 ? Window.Windowed : Window.FullScreen
    width: 1720; height: 720
    title: "Login preview"

    property bool primaryScreen: true
    property var config: ({ background: "background.jpg", font: "Adwaita Sans", accent: "#967EFB", defaultSession: "uwsm", clockFormat: "h:mm" })
    property var keyboard: ({ capsLock: false })
    property alias userModel: um
    property alias sessionModel: sm
    property alias sddm: backend

    ListModel { id: um; property int lastIndex: 0; ListElement { name: "user"; realName: ""; icon: "" } }
    ListModel { id: sm; property int lastIndex: 0; ListElement { name: "Hyprland" } ListElement { name: "Hyprland (uwsm-managed)" } }
    QtObject {
        id: backend
        property bool canSuspend: true; property bool canReboot: true; property bool canPowerOff: true
        signal loginFailed(); signal loginSucceeded()
        property string attempt
        function login(user, pw, session) { attempt = pw; reply.start() }
        function suspend() {} function reboot() {} function powerOff() {}
    }
    Timer { id: reply; interval: 700; onTriggered: backend.attempt === "ok" ? (backend.loginSucceeded(), done.start()) : backend.loginFailed() }
    Timer { id: done; interval: 500; onTriggered: Qt.quit() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }

    Loader { id: l; anchors.fill: parent; source: "dotfiles/Main.qml"; focus: true }

    // `-- --shot DIR`: save screenshots of the idle, typing and failed states, then quit
    readonly property int shotArg: Qt.application.arguments.indexOf("--shot")
    function shot(name, then) { l.item.grabToImage(r => { r.saveToFile(Qt.application.arguments[shotArg + 1] + "/" + name + ".png"); then() }) }
    function findInput(i) { if (i.echoMode !== undefined) return i; for (const c of i.children) { const r = findInput(c); if (r) return r } return null }
    Timer {
        interval: 1500; running: win.shotArg > 0
        onTriggered: win.shot("idle", () => { win.findInput(l.item).text = "password"; t2.start() })
    }
    Timer { id: t2; interval: 500; onTriggered: win.shot("typing", () => { l.item.submit(); t3.start() }) }
    Timer { id: t3; interval: 1600; onTriggered: win.shot("failed", Qt.quit) }
}
