import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../services"

// Toasts in the top-right corner of the focused monitor.
PanelWindow {
    id: win

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: Notifs.popups.length > 0 || list.count > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-notifications"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; right: true }
    margins { top: 54; right: 12 }
    implicitWidth: 380
    implicitHeight: Math.max(1, list.contentHeight)

    ListView {
        id: list
        anchors.fill: parent
        spacing: 8
        interactive: false
        model: ScriptModel { values: Notifs.popups }

        delegate: NotificationCard {
            required property var modelData
            width: ListView.view.width
            notif: modelData
            popup: true
        }

        add: Transition {
            NumberAnimation { property: "x"; from: 400; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 }
        }
        remove: Transition {
            NumberAnimation { property: "x"; to: 400; duration: 220; easing.type: Easing.InCubic }
            NumberAnimation { property: "opacity"; to: 0; duration: 200 }
        }
        // Also finish x/opacity: an add transition interrupted by a newer
        // notification would otherwise leave the card invisible.
        displaced: Transition {
            NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { property: "x"; to: 0; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; to: 1; duration: 200 }
        }
    }
}
