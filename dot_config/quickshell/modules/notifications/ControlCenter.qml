import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../services"

// Right-side panel: date, calendar, notification history, do-not-disturb.
// Opened from the clock / bell, or `qs ipc call notifications toggle` (SUPER+N).
PanelWindow {
    id: panel

    readonly property bool open: Notifs.centerOpen

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open || card.x < card.width + 20
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-center"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; right: true }
    margins { top: 54; bottom: 12; right: 12 }
    implicitWidth: 400

    HyprlandFocusGrab {
        active: panel.open
        windows: [panel]
        onCleared: Notifs.setCenter(false)
    }

    Rectangle {
        id: card
        width: parent.width
        height: parent.height
        x: panel.open ? 0 : width + 40
        Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        radius: Theme.radius
        color: Theme.background
        border.width: 1
        border.color: Qt.alpha(Theme.outlineVariant, 0.6)

        Keys.onEscapePressed: Notifs.setCenter(false)
        focus: panel.open

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            // ── Big clock ─────────────────────────────────────────────
            ColumnLayout {
                spacing: 0
                Text {
                    id: bigClock
                    text: Qt.formatTime(new Date(), "hh:mm")
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: 44; bold: true }
                    Timer {
                        interval: 1000
                        running: panel.visible
                        repeat: true
                        triggeredOnStart: true
                        onTriggered: bigClock.text = Qt.formatTime(new Date(), "hh:mm")
                    }
                }
                Text {
                    text: Qt.formatDate(new Date(), "dddd, MMMM d")
                    color: Theme.primary
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: calendar.implicitHeight + 24
                radius: Theme.radius
                color: Qt.alpha(Theme.surfaceContainer, 0.7)
                Calendar {
                    id: calendar
                    anchors.fill: parent
                    anchors.margins: 12
                }
            }

            // ── Notifications header ─────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: "Notifications"
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeLarge; bold: true }
                    Layout.fillWidth: true
                }
                Repeater {
                    model: [
                        { icon: Notifs.dnd ? "󰂛" : "󰂚", tip: "dnd", active: Notifs.dnd },
                        { icon: "󰎟", tip: "clear", active: false }
                    ]
                    Rectangle {
                        required property var modelData
                        implicitWidth: 32
                        implicitHeight: 28
                        radius: 14
                        color: modelData.active ? Theme.primary : btnHover.hovered ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            color: modelData.active ? Theme.primaryText : Theme.text
                            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
                        }
                        HoverHandler { id: btnHover }
                        TapHandler {
                            onTapped: modelData.tip === "dnd" ? Notifs.dnd = !Notifs.dnd : Notifs.clearAll()
                        }
                    }
                }
            }

            // ── History ──────────────────────────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: history
                    anchors.fill: parent
                    clip: true
                    spacing: 8
                    model: ScriptModel { values: Notifs.list }
                    delegate: NotificationCard {
                        required property var modelData
                        width: ListView.view.width
                        notif: modelData
                    }
                    remove: Transition {
                        NumberAnimation { property: "opacity"; to: 0; duration: 160 }
                    }
                    displaced: Transition {
                        NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    visible: history.count === 0
                    spacing: 6
                    Text {
                        text: Notifs.dnd ? "󰂛" : "󰂜"
                        color: Theme.textDim
                        font { family: Theme.fontFamily; pixelSize: 40 }
                        Layout.alignment: Qt.AlignHCenter
                    }
                    Text {
                        text: Notifs.dnd ? "Do not disturb is on" : "All caught up"
                        color: Theme.textDim
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }
    }
}
