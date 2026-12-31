import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    width: Screen.width; height: Screen.height
    color: "#101014"

    readonly property real u: Math.max(0.7, height / 1200)
    readonly property string fontFamily: config.font || "Inter"
    readonly property color accent: config.accent || "#967EFB"
    readonly property bool primary: typeof primaryScreen === "undefined" || primaryScreen

    property int userIndex: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    property bool busy: false
    property bool failed: false

    readonly property var user: users.count > userIndex ? users.itemAt(userIndex) : null
    readonly property var session: sessions.count > sessionIndex ? sessions.itemAt(sessionIndex) : null
    readonly property string displayName: {
        if (!user) return ""
        const n = user.realName || user.login
        return n.charAt(0).toUpperCase() + n.slice(1)
    }

    function submit() {
        if (busy || !user) return
        failed = false
        busy = true
        sddm.login(user.login, password.text, sessionIndex)
    }

    // The models only expose their roles to delegates, so mirror them here
    Repeater {
        id: users
        model: userModel
        Item {
            required property var model
            readonly property string login: model.name || ""
            readonly property string realName: model.realName || ""
            readonly property string face: model.icon || ""
        }
    }
    Repeater {
        id: sessions
        model: sessionModel
        Item {
            required property var model
            readonly property string title: model.name || ""
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.failed = true
            password.text = ""
            password.forceActiveFocus()
            shake.restart()
        }
        function onLoginSucceeded() { leave.start() }
    }

    Image {
        anchors.fill: parent
        source: config.background || ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#38000000" }
            GradientStop { position: 0.45; color: "#1c000000" }
            GradientStop { position: 1.0; color: "#80000000" }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: password.forceActiveFocus() }

    Item {
        id: ui
        anchors.fill: parent
        visible: root.primary
        opacity: 0

        // Clock
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.13 }
            spacing: 2 * root.u
            Text {
                id: date
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#ffffff"; opacity: 0.82
                font { family: root.fontFamily; pixelSize: 21 * root.u; weight: Font.Medium }
            }
            Text {
                id: clock
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#ffffff"
                font { family: root.fontFamily; pixelSize: 118 * root.u; weight: Font.Light; letterSpacing: -4 * root.u; features: { "tnum": 1 } }
            }
            Timer {
                interval: 1000; running: true; repeat: true; triggeredOnStart: true
                onTriggered: {
                    const now = new Date()
                    clock.text = Qt.formatTime(now, config.clockFormat || "h:mm")
                    date.text = Qt.formatDate(now, "dddd, MMMM d")
                }
            }
        }

        // Login
        Column {
            id: login
            property real shift: 0
            anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: shift; top: parent.top; topMargin: parent.height * 0.56 }
            spacing: 0

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 88 * root.u; height: width; radius: width / 2
                color: "#26ffffff"
                border { width: 1; color: "#40ffffff" }
                Text {
                    anchors.centerIn: parent
                    text: root.displayName.charAt(0)
                    color: "#ffffff"
                    font { family: root.fontFamily; pixelSize: 36 * root.u; weight: Font.Medium }
                }
            }
            Item { width: 1; height: 16 * root.u }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.displayName
                color: "#ffffff"
                font { family: root.fontFamily; pixelSize: 21 * root.u; weight: Font.DemiBold; letterSpacing: -0.2 * root.u }
                MouseArea {
                    anchors.fill: parent
                    enabled: users.count > 1
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: { root.userIndex = (root.userIndex + 1) % users.count; password.text = ""; password.forceActiveFocus() }
                }
            }
            Item { width: 1; height: 20 * root.u }

            Item {
                width: 300 * root.u; height: 46 * root.u

                Rectangle { // focus glow
                    anchors { fill: parent; margins: -3 * root.u }
                    radius: 15 * root.u
                    color: "transparent"
                    border { width: 3 * root.u; color: root.failed ? "#FF6B6B" : root.accent }
                    opacity: password.activeFocus ? 0.38 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 12 * root.u
                    color: password.activeFocus ? "#30ffffff" : "#22ffffff"
                    border { width: 1; color: password.activeFocus ? "#66ffffff" : "#33ffffff" }
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
                TextInput {
                    id: password
                    anchors { fill: parent; leftMargin: 16 * root.u; rightMargin: 50 * root.u }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    activeFocusOnTab: true
                    readOnly: root.busy
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: "#ffffff"
                    selectionColor: root.accent
                    font { family: root.fontFamily; pixelSize: 16 * root.u; letterSpacing: text ? 2 * root.u : 0 }
                    cursorDelegate: Rectangle {
                        width: Math.max(1, 1.5 * root.u); color: "#ffffff"
                        visible: password.activeFocus && !root.busy
                        SequentialAnimation on opacity {
                            running: true; loops: Animation.Infinite
                            PauseAnimation { duration: 500 }
                            NumberAnimation { to: 0; duration: 120 }
                            PauseAnimation { duration: 350 }
                            NumberAnimation { to: 1; duration: 120 }
                        }
                    }
                    onTextEdited: root.failed = false
                    Keys.onReturnPressed: root.submit()
                    Keys.onEnterPressed: root.submit()
                    Keys.onEscapePressed: text = ""
                    Accessible.name: "Password"
                }
                Text {
                    anchors { left: password.left; verticalCenter: parent.verticalCenter }
                    visible: !password.text
                    leftPadding: 3 * root.u
                    text: "Password"
                    color: "#ffffff"; opacity: 0.6
                    font { family: root.fontFamily; pixelSize: 16 * root.u }
                }
                Rectangle {
                    anchors { right: parent.right; rightMargin: 7 * root.u; verticalCenter: parent.verticalCenter }
                    width: 32 * root.u; height: width; radius: 8 * root.u
                    color: submitArea.containsMouse ? Qt.lighter(root.accent, 1.12) : root.accent
                    opacity: password.text || root.busy ? 1 : 0
                    scale: opacity ? 1 : 0.8
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Image {
                        anchors.centerIn: parent
                        width: 17 * root.u; height: width
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: "icons/arrow.svg"
                        SequentialAnimation on opacity {
                            running: root.busy; loops: Animation.Infinite; alwaysRunToEnd: true
                            NumberAnimation { to: 0.3; duration: 450 }
                            NumberAnimation { to: 1; duration: 450 }
                        }
                    }
                    MouseArea { id: submitArea; anchors.fill: parent; hoverEnabled: true; enabled: password.text; cursorShape: Qt.PointingHandCursor; onClicked: root.submit() }
                }
            }
            Item { width: 1; height: 14 * root.u }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 18 * root.u
                text: root.failed ? "Incorrect password. Try again." : keyboard.capsLock ? "Caps Lock is on" : ""
                color: root.failed ? "#FFB4B4" : "#ffffff"
                opacity: 0.9
                font { family: root.fontFamily; pixelSize: 13 * root.u; weight: Font.Medium }
            }
        }

        // Session picker: click to switch
        Item {
            id: picker
            visible: sessions.count > 1
            anchors { left: parent.left; bottom: parent.bottom; margins: 32 * root.u }
            width: sessionText.width + 28 * root.u; height: 40 * root.u
            activeFocusOnTab: true
            function next() { root.sessionIndex = (root.sessionIndex + 1) % sessions.count }
            Keys.onReturnPressed: next()
            Keys.onSpacePressed: next()
            Rectangle {
                anchors.fill: parent; radius: height / 2; color: "#ffffff"
                opacity: sessionArea.containsMouse || picker.activeFocus ? 0.14 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
            }
            Text {
                id: sessionText
                anchors.centerIn: parent
                text: root.session ? root.session.title.replace(" (uwsm-managed)", "") + (/uwsm/i.test(root.session.title) ? "" : " (basic)") : ""
                color: "#ffffff"; opacity: 0.7
                font { family: root.fontFamily; pixelSize: 13 * root.u; weight: Font.Medium }
            }
            MouseArea { id: sessionArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: picker.next() }
        }

        Row {
            anchors { right: parent.right; bottom: parent.bottom; margins: 32 * root.u }
            spacing: 6 * root.u
            IconButton { u: root.u; icon: "sleep"; label: "Sleep"; visible: sddm.canSuspend; onActivated: sddm.suspend() }
            IconButton { u: root.u; icon: "restart"; label: "Restart"; visible: sddm.canReboot; onActivated: sddm.reboot() }
            IconButton { u: root.u; icon: "power"; label: "Shut down"; visible: sddm.canPowerOff; onActivated: sddm.powerOff() }
        }
    }

    NumberAnimation { id: enter; target: ui; property: "opacity"; to: 1; duration: 600; easing.type: Easing.OutCubic }
    NumberAnimation { id: leave; target: ui; property: "opacity"; to: 0; duration: 250; easing.type: Easing.InCubic }
    SequentialAnimation {
        id: shake
        NumberAnimation { target: login; property: "shift"; to: -10 * root.u; duration: 55 }
        NumberAnimation { target: login; property: "shift"; to: 9 * root.u; duration: 80 }
        NumberAnimation { target: login; property: "shift"; to: -6 * root.u; duration: 75 }
        NumberAnimation { target: login; property: "shift"; to: 3 * root.u; duration: 70 }
        NumberAnimation { target: login; property: "shift"; to: 0; duration: 65 }
    }

    Component.onCompleted: {
        const want = (config.defaultSession || "").toLowerCase()
        for (let i = 0; want && i < sessions.count; i++)
            if (sessions.itemAt(i).title.toLowerCase().includes(want)) { sessionIndex = i; break }
        password.forceActiveFocus()
        enter.start()
    }
}
