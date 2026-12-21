import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"

// Session menu: `qs ipc call session toggle` (SUPER+Escape).
// Keys: ←→ move · Enter confirm · first letter (l/s/o/r/p) · Esc close
PanelWindow {
    id: menu

    property bool open: false
    property int current: 0
    readonly property var actions: [
        { key: "l", icon: "󰌾", label: "Lock", cmd: ["loginctl", "lock-session"] },
        { key: "s", icon: "󰤄", label: "Suspend", cmd: ["systemctl", "suspend"] },
        { key: "o", icon: "󰍃", label: "Log out", cmd: ["sh", "-c", "systemctl --user is-active --quiet 'wayland-wm@*.service' && exec uwsm stop; exec hyprctl dispatch 'hl.dsp.exit()'"] },
        { key: "r", icon: "󰜉", label: "Reboot", cmd: ["systemctl", "reboot"] },
        { key: "p", icon: "󰐥", label: "Power off", cmd: ["systemctl", "poweroff"] }
    ]

    visible: open || row.opacity > 0
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "session-menu"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    function run(i) {
        open = false;
        Quickshell.execDetached(actions[i].cmd);
    }

    IpcHandler {
        target: "session"
        function toggle(): void {
            menu.open = !menu.open;
            if (menu.open) { menu.current = 0; keys.forceActiveFocus(); }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.surface, 0.6)
        opacity: row.opacity
        MouseArea { anchors.fill: parent; onClicked: menu.open = false }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Escape) menu.open = false;
            else if (k === Qt.Key_Left || k === Qt.Key_H) menu.current = (menu.current + menu.actions.length - 1) % menu.actions.length;
            else if (k === Qt.Key_Right || k === Qt.Key_Tab) menu.current = (menu.current + 1) % menu.actions.length;
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) menu.run(menu.current);
            else {
                const i = menu.actions.findIndex(a => a.key === event.text.toLowerCase());
                if (i < 0) return;
                menu.run(i);
            }
            event.accepted = true;
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 18
        opacity: menu.open ? 1 : 0
        scale: menu.open ? 1 : 0.9
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

        Repeater {
            model: menu.actions
            Rectangle {
                id: btn
                required property var modelData
                required property int index
                readonly property bool active: menu.current === index || bMouse.containsMouse
                implicitWidth: 128
                implicitHeight: 128
                radius: Theme.radius + 8
                color: active ? (index >= 3 ? Theme.error : Theme.primary) : Qt.alpha(Theme.surfaceContainerHigh, 0.95)
                border.width: 1
                border.color: Theme.outlineVariant
                Behavior on color { ColorAnimation { duration: 140 } }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: btn.modelData.icon
                        color: btn.active ? Theme.primaryText : Theme.text
                        font { family: Theme.fontFamily; pixelSize: 40 }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: btn.modelData.label
                        color: btn.active ? Theme.primaryText : Theme.textMuted
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal; bold: true }
                    }
                }
                MouseArea {
                    id: bMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: menu.current = btn.index
                    onClicked: menu.run(btn.index)
                }
            }
        }
    }
}
