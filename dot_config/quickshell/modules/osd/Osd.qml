import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "../../config"

// On-screen display for volume / mic mute (follows PipeWire, so any tool
// that changes volume triggers it) and brightness (`qs ipc call osd brightness`,
// called by the brightness keybinds after brightnessctl).
PanelWindow {
    id: osd

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    property string icon: ""
    property real value: 0
    property string label: ""
    property bool shown: false
    property bool ready: false

    function show(icon, value, label) {
        if (!ready)
            return;
        osd.icon = icon;
        osd.value = value;
        osd.label = label;
        shown = true;
        hideTimer.restart();
    }

    function showVolume() {
        const a = sink?.audio;
        if (!a)
            return;
        const pct = Math.round(a.volume * 100);
        const icon = a.muted ? "󰝟" : pct < 34 ? "󰕿" : pct < 67 ? "󰖀" : "󰕾";
        show(icon, a.muted ? 0 : a.volume, a.muted ? "muted" : pct + "%");
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: shown || box.opacity > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-osd"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors.bottom: true
    margins.bottom: 90
    implicitWidth: 320
    implicitHeight: 56
    // Click-through.
    mask: Region {}

    PwObjectTracker {
        objects: [osd.sink, osd.source]
    }

    // Don't flash the OSD for the initial values when the shell starts.
    Timer {
        interval: 1500
        running: true
        onTriggered: osd.ready = true
    }

    Timer {
        id: hideTimer
        interval: 1400
        onTriggered: osd.shown = false
    }

    Connections {
        target: osd.sink?.audio ?? null
        function onVolumeChanged() { osd.showVolume(); }
        function onMutedChanged() { osd.showVolume(); }
    }

    Connections {
        target: osd.source?.audio ?? null
        function onMutedChanged() {
            const m = osd.source.audio.muted;
            osd.show(m ? "󰍭" : "󰍬", m ? 0 : osd.source.audio.volume, m ? "mic muted" : "mic on");
        }
    }

    Process {
        id: brightnessProc
        // brightnessctl -m → device,class,current,percent%,max
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const pct = parseInt(text.trim().split(",")[3]);
                if (!isNaN(pct))
                    osd.show(pct < 34 ? "󰃞" : pct < 67 ? "󰃟" : "󰃠", pct / 100, pct + "%");
            }
        }
    }

    IpcHandler {
        target: "osd"
        function brightness(): void {
            brightnessProc.running = true;
        }
        function volume(): void {
            osd.showVolume();
        }
    }

    Rectangle {
        id: box
        anchors.fill: parent
        radius: height / 2
        color: Theme.background
        border.width: 1
        border.color: Qt.alpha(Theme.outlineVariant, 0.6)
        opacity: osd.shown ? 1 : 0
        scale: osd.shown ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 14

            Text {
                text: osd.icon
                color: Theme.primary
                font { family: Theme.fontFamily; pixelSize: 22 }
                Layout.preferredWidth: 24
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3
                color: Theme.surfaceContainerHighest
                Rectangle {
                    width: parent.width * Math.min(1, osd.value)
                    height: parent.height
                    radius: 3
                    color: osd.value > 1 ? Theme.error : Theme.primary
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
            }

            Text {
                text: osd.label
                color: Theme.text
                horizontalAlignment: Text.AlignRight
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal; bold: true }
                Layout.preferredWidth: 72
            }
        }
    }
}
