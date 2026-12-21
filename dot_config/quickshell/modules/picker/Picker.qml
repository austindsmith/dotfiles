import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../config"

// Theme picker: presets + wallpapers. Toggle with `qs ipc call picker toggle` (SUPER+W).
// Keys: arrows/hjkl move · Enter apply · Tab switch presets/wallpapers · m dark/light · r random · Esc close
PanelWindow {
    id: picker

    property bool open: false
    property var presets: []
    property var walls: []
    property bool presetsFocused: false
    readonly property string themeBin: Quickshell.env("HOME") + "/.local/bin/theme"

    visible: open || card.opacity > 0
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "theme-picker"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    function show() {
        presetProc.running = true;
        wallProc.running = true;
        open = true;
        grid.forceActiveFocus();
    }
    function hide() { open = false; }
    function apply(args) {
        Quickshell.execDetached([themeBin].concat(args));
        hide();
    }
    function basename(p) { return p.split("/").pop().replace(/\.[^.]+$/, "").replace(/[-_]/g, " "); }

    IpcHandler {
        target: "picker"
        function toggle(): void { picker.open ? picker.hide() : picker.show(); }
    }

    Process {
        id: presetProc
        command: [picker.themeBin, "presets", "--json"]
        stdout: StdioCollector {
            onStreamFinished: { try { picker.presets = JSON.parse(text); } catch (e) { picker.presets = []; } }
        }
    }
    Process {
        id: wallProc
        command: [picker.themeBin, "walls", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { picker.walls = JSON.parse(text); } catch (e) { picker.walls = []; }
                const i = picker.walls.indexOf(Theme.wallpaper);
                if (i >= 0) grid.currentIndex = i;
            }
        }
    }

    // Dimmed backdrop; click outside the card to close.
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.surface, 0.45)
        opacity: card.opacity
        MouseArea { anchors.fill: parent; onClicked: picker.hide() }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 120, 1180)
        height: Math.min(parent.height - 120, 760)
        radius: Theme.radius + 6
        color: Qt.alpha(Theme.surfaceContainer, 0.96)
        border.width: 1
        border.color: Theme.outlineVariant

        opacity: picker.open ? 1 : 0
        scale: picker.open ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }

        MouseArea { anchors.fill: parent } // swallow clicks

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 14

            // ── Header ─────────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "󰏘  Themes"
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: 22; bold: true }
                }
                Text {
                    Layout.leftMargin: 8
                    text: Theme.wallpaper ? picker.basename(Theme.wallpaper) : ""
                    color: Theme.textMuted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
                }

                Chip { label: "  dark"; active: Theme.dark; onClicked: picker.apply(["mode", "dark"]) }
                Chip { label: "  light"; active: !Theme.dark; onClicked: picker.apply(["mode", "light"]) }
                Chip { label: "  random"; onClicked: picker.apply(["random"]) }
                Chip { label: "  preset"; onClicked: picker.apply(["random", "--preset"]) }
            }

            // ── Presets ────────────────────────────────────────────────────
            Text {
                text: "PRESETS"
                color: picker.presetsFocused ? Theme.primary : Theme.textDim
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall; bold: true; letterSpacing: 1.5 }
            }

            ListView {
                id: presetList
                Layout.fillWidth: true
                Layout.preferredHeight: 116
                orientation: ListView.Horizontal
                spacing: 12
                clip: true
                model: picker.presets
                highlightMoveDuration: 150
                boundsBehavior: Flickable.StopAtBounds

                delegate: ClippingRectangle {
                    id: pcard
                    required property var modelData
                    required property int index
                    readonly property bool current: picker.presetsFocused && ListView.isCurrentItem
                    width: 190
                    height: 112
                    radius: Theme.radius
                    color: Theme.surfaceContainerHighest
                    border.width: current ? 3 : 0
                    border.color: Theme.primary
                    scale: pMouse.containsMouse || current ? 1.0 : 0.96
                    Behavior on scale { NumberAnimation { duration: 140 } }

                    Image {
                        anchors.fill: parent
                        source: pcard.modelData.wallpaper ? "file://" + pcard.modelData.wallpaper : ""
                        sourceSize.width: 380
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 34
                        gradient: Gradient {
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.75) }
                        }
                    }
                    Text {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
                        text: (pcard.modelData.mode === "light" ? " " : " ") + pcard.modelData.name
                        color: "white"
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall; bold: true }
                    }
                    Rectangle { // accent swatch for fixed-color presets
                        visible: pcard.modelData.color !== ""
                        anchors { right: parent.right; top: parent.top; margins: 8 }
                        width: 14; height: 14; radius: 7
                        color: pcard.modelData.color || "transparent"
                        border.width: 2; border.color: "white"
                    }
                    MouseArea {
                        id: pMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: picker.apply(["preset", pcard.modelData.id])
                    }
                }
            }

            // ── Wallpapers ─────────────────────────────────────────────────
            Text {
                text: "WALLPAPERS  ·  " + picker.walls.length
                color: picker.presetsFocused ? Theme.textDim : Theme.primary
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall; bold: true; letterSpacing: 1.5 }
            }

            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                focus: true
                model: picker.walls
                readonly property int cols: Math.max(1, Math.floor(width / 226))
                cellWidth: width / cols
                cellHeight: cellWidth * 0.62
                highlightMoveDuration: 120
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: true

                delegate: Item {
                    id: cell
                    required property string modelData
                    required property int index
                    readonly property bool selected: !picker.presetsFocused && GridView.isCurrentItem
                    readonly property bool isCurrentWall: modelData === Theme.wallpaper
                    width: grid.cellWidth
                    height: grid.cellHeight

                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 6
                        radius: Theme.radius
                        color: Theme.surfaceContainerHighest
                        border.width: cell.selected ? 3 : cell.isCurrentWall ? 2 : 0
                        border.color: cell.selected ? Theme.primary : Theme.tertiary
                        scale: wMouse.containsMouse || cell.selected ? 1.0 : 0.965
                        Behavior on scale { NumberAnimation { duration: 140 } }

                        Image {
                            anchors.fill: parent
                            source: "file://" + cell.modelData
                            sourceSize.width: 420
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }
                        Text {
                            visible: wMouse.containsMouse || cell.selected
                            anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
                            text: picker.basename(cell.modelData)
                            color: "white"
                            style: Text.Outline
                            styleColor: Qt.rgba(0, 0, 0, 0.6)
                            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall; bold: true }
                        }
                    }
                    MouseArea {
                        id: wMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: picker.apply(["set", cell.modelData])
                    }
                }

                Keys.onPressed: event => {
                    const k = event.key;
                    if (k === Qt.Key_Escape) { picker.hide(); event.accepted = true; return; }
                    if (k === Qt.Key_Tab || k === Qt.Key_Backtab) { picker.presetsFocused = !picker.presetsFocused; event.accepted = true; return; }
                    if (k === Qt.Key_M) { picker.apply(["mode", "toggle"]); event.accepted = true; return; }
                    if (k === Qt.Key_R) { picker.apply(["random"]); event.accepted = true; return; }
                    const left = k === Qt.Key_Left || k === Qt.Key_H, right = k === Qt.Key_Right || k === Qt.Key_L;
                    const up = k === Qt.Key_Up || k === Qt.Key_K, down = k === Qt.Key_Down || k === Qt.Key_J;
                    const enter = k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space;
                    if (picker.presetsFocused) {
                        if (left) presetList.decrementCurrentIndex();
                        else if (right) presetList.incrementCurrentIndex();
                        else if (down) picker.presetsFocused = false;
                        else if (enter && presetList.currentItem) picker.apply(["preset", picker.presets[presetList.currentIndex].id]);
                        else return;
                    } else {
                        if (left) grid.moveCurrentIndexLeft();
                        else if (right) grid.moveCurrentIndexRight();
                        else if (down) grid.moveCurrentIndexDown();
                        else if (up) { if (grid.currentIndex < grid.cols) picker.presetsFocused = true; else grid.moveCurrentIndexUp(); }
                        else if (enter && grid.currentIndex >= 0) picker.apply(["set", picker.walls[grid.currentIndex]]);
                        else return;
                    }
                    event.accepted = true;
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "↑↓←→ move · Enter apply · Tab presets/wallpapers · m dark/light · r random · Esc close"
                color: Theme.textDim
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
            }
        }
    }
}
