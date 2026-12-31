pragma Singleton
// Notification server. Cards pop up, then stay in the panel until dismissed.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool dnd: false
    property int unread: 0
    property var popups: []   // shown on screen right now, newest first
    property var times: ({})  // id -> when it arrived
    readonly property var all: [...server.trackedNotifications.values].reverse()
    readonly property int keep: 50

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            root.times[n.id] = new Date();
            n.closed.connect(() => root.hide(n));

            if (Ui.panel === "notifications")
                return;
            if (!n.transient)
                root.unread++;
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.popups = [n, ...root.popups.filter(p => p !== n)].slice(0, 5);

            const list = server.trackedNotifications.values;
            if (list.length > root.keep)
                list[0].dismiss();
        }
    }

    Connections {
        target: Ui
        function onPanelChanged() {
            if (Ui.panel === "notifications") {
                root.unread = 0;
                root.popups = [];
            }
        }
    }

    // Take the card off screen; it stays in the panel
    function hide(n) {
        if (popups.indexOf(n) >= 0)
            popups = popups.filter(p => p !== n);
    }

    function timedOut(n) {
        hide(n);
        if (n.transient)
            n.expire();
    }

    // What clicking the card does
    function activate(n) {
        const action = n.actions.find(a => a.identifier === "default");
        if (action)
            action.invoke();
        if (n && !n.resident)
            n.dismiss();
        Ui.close();
    }

    function clear() {
        for (const n of [...server.trackedNotifications.values])
            n.dismiss();
        unread = 0;
    }

    function ago(id, now) {
        const t = times[id];
        if (!t)
            return "";
        const min = Math.floor((now - t) / 60000);
        return min < 1 ? "now" : min < 60 ? min + "m" : min < 1440 ? Math.floor(min / 60) + "h" : Math.floor(min / 1440) + "d";
    }
}
