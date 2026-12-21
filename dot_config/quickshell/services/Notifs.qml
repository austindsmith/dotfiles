pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Notification daemon (replaces swaync). Owns org.freedesktop.Notifications,
// so only one of quickshell / swaync / mako / dunst may run at a time.
// IPC: qs ipc call notifications toggle | dnd | clear
Singleton {
    id: root

    property bool dnd: false
    property bool centerOpen: false
    property real centerClosedAt: 0
    // Notifications currently shown as popups (newest first).
    property var popups: []
    // Receive time by notification id (the protocol has no timestamp).
    property var times: ({})

    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: server.trackedNotifications.values.length

    function dismissPopup(n) {
        popups = popups.filter(p => p !== n);
    }

    // Popup timed out: transient notifications don't go to history.
    function timeoutPopup(n) {
        dismissPopup(n);
        if (n?.transient)
            n.expire();
    }

    function clearAll() {
        popups = [];
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }

    function setCenter(open) {
        // A click on the bar first clears the focus grab (closing the panel)
        // and then toggles; ignore that immediate re-open.
        if (open && Date.now() - centerClosedAt < 250)
            return;
        if (!open && centerOpen)
            centerClosedAt = Date.now();
        centerOpen = open;
        if (open)
            popups = [];
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            root.times[n.id] = new Date();
            n.closed.connect(() => root.dismissPopup(n));
            const critical = n.urgency === NotificationUrgency.Critical;
            if (critical || (!root.dnd && !root.centerOpen))
                root.popups = [n, ...root.popups.filter(p => p !== n)].slice(0, 5);
            else if (n.transient)
                n.expire();
        }
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void {
            root.setCenter(!root.centerOpen);
        }
        function dnd(): void {
            root.dnd = !root.dnd;
        }
        function clear(): void {
            root.clearAll();
        }
    }
}
