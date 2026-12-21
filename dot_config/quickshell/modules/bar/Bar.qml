import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../../config"
import "../../services"

Variants {
    model: Quickshell.screens


    PanelWindow {
        id: root
        required property var modelData
        screen: modelData

        // The Hyprland monitor this bar is drawn on, so workspace state is
        // scoped to this screen instead of whichever one happens to be focused.
        readonly property var monitor: Hyprland.monitors.values.find(m => m.name === root.modelData?.name) ?? null
        readonly property int activeWorkspace: monitor?.activeWorkspace?.id ?? -1
        readonly property bool monitorFocused: monitor !== null && Hyprland.focusedMonitor === monitor
        property string activeSpecial: ""

        onMonitorChanged: activeSpecial = monitor?.lastIpcObject?.specialWorkspace?.name ?? ""

        Connections {
            target: Hyprland
            function onRawEvent(event) {
                if (event.name !== "activespecial")
                    return;
                const parts = event.data.split(",");
                if (parts[1] === root.monitor?.name)
                    root.activeSpecial = parts[0];
            }
        }

        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 32
        color: "transparent"

        margins {
            top: 12
            left: 12
            right: 12
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.background
            radius: Theme.radius
            border.width: 1
            border.color: Qt.alpha(Theme.outlineVariant, 0.5)
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 14

            // ── Left: workspaces ───────────────────────────────────────────
            RowLayout {
                id: leftSection
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: 9

                    Rectangle {
                        id: wsPill
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)
                        readonly property bool isActive: root.activeWorkspace === wsId

                        implicitWidth: isActive ? 34 : 26
                        implicitHeight: 22
                        radius: Theme.radiusSmall
                        color: isActive ? (root.monitorFocused ? Theme.primary : Theme.selection) : wsMouse.containsMouse ? Theme.hover : "transparent"

                        Behavior on implicitWidth { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 180 } }

                        BarLabel {
                            anchors.centerIn: parent
                            text: wsPill.wsId
                            color: wsPill.isActive ? (root.monitorFocused ? Theme.primaryText : Theme.primary) : (wsPill.ws ? Theme.text : Theme.textDim)
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsPill.wsId + " })")
                        }
                    }
                }

                Sep {}

                Repeater {
                    model: ScriptModel {
                        // Hyprland >= 0.57 no longer gives special workspaces a
                        // (negative) numeric id over IPC, so match on the name.
                        values: Hyprland.workspaces.values.filter(w => w.name?.startsWith("special:"))
                    }

                    Rectangle {
                        id: specialPill

                        required property var modelData
                        readonly property string shortName: modelData.name.replace("special:", "")
                        readonly property bool shown: root.activeSpecial === modelData.name

                        implicitWidth: label.implicitWidth + 18
                        implicitHeight: 22
                        radius: Theme.radiusSmall
                        color: shown ? Theme.selectionAlt : "transparent"

                        BarLabel {
                            id: label
                            anchors.centerIn: parent
                            text: specialPill.shortName
                            color: specialPill.shown ? Theme.tertiary : Theme.textMuted
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: Hyprland.dispatch('hl.dsp.workspace.toggle_special("' + specialPill.shortName + '")')
                        }
                    }
                }
            }

            // ── Center: clock ──────────────────────────────────────────────
            BarLabel {
                id: clock
                anchors.centerIn: parent
                color: Theme.text
                text: Qt.formatDateTime(new Date(), "ddd, MMM dd  ·  hh:mm AP")
                Timer {
                    interval: 1000
                    running: true
                    repeat: true
                    onTriggered: clock.text = Qt.formatDateTime(new Date(), "ddd, MMM dd  ·  hh:mm AP")
                }
                // Click: calendar + notifications panel
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: Notifs.setCenter(!Notifs.centerOpen)
                }
            }

            // ── Next to the clock: now playing ────────────────────────────
            Media {
                anchors.left: clock.right
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
            }

            // ── Right: tray, stats, battery, audio, theme ─────────────────
            RowLayout {
                id: rightSection
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                IconTray {}

                Sep {}

                BarLabel {
                    text: "󰻠 " + SystemStats.cpu + "%"
                    color: SystemStats.cpu > 85 ? Theme.error : Theme.primary
                }

                BarLabel {
                    text: "󰍛 " + SystemStats.mem + "%"
                    color: SystemStats.mem > 85 ? Theme.error : Theme.tertiary
                }

                Battery {}

                Sep {}

                Audio {}

                NetworkButton {}

                BluetoothButton {}

                Sep {}

                NotifButton {}

                BarLabel {
                    text: "󰏘"
                    color: themeMouse.containsMouse ? Theme.primary : Theme.textMuted
                    font.pixelSize: Theme.fontSizeNormal + 2

                    MouseArea {
                        id: themeMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        // left: picker · right: random wallpaper · middle: dark/light
                        onClicked: event => {
                            if (event.button === Qt.LeftButton)
                                Quickshell.execDetached(["qs", "ipc", "call", "picker", "toggle"]);
                            else if (event.button === Qt.RightButton)
                                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/theme", "random"]);
                            else
                                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/theme", "mode", "toggle"]);
                        }
                    }
                }

                BarLabel {
                    text: "⏻"
                    color: powerMouse.containsMouse ? Theme.error : Theme.textMuted

                    MouseArea {
                        id: powerMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        onClicked: Quickshell.execDetached(["qs", "ipc", "call", "session", "toggle"])
                    }
                }
            }
        }
    }
}
