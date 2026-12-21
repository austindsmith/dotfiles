import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.LocalStorage
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Wayland
import "../../config"

PanelWindow {
    id: launcher
    visible: false
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            launcher.visible = !launcher.visible;

            if (launcher.visible) {
                input.text = "";
                input.forceActiveFocus();
            }
        }
    }
    onVisibleChanged: {
        if (visible) {
            input.text = "";
            input.forceActiveFocus();
        }
    }
    property string query: ""

    function launchSelected() {
        if (list.currentItem && list.currentItem.modelData) {
            list.currentItem.modelData.execute();
            launcher.visible = false;
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: launcher.visible = false
    }

    Rectangle {
        id: box
        anchors.centerIn: parent
        width: 600
        height: 420
        radius: Theme.radius + 4
        color: Qt.alpha(Theme.surfaceContainer, 0.94)
        border.width: 1
        border.color: Theme.outlineVariant
        clip: true

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            RowLayout {
                IconImage {
                    Layout.leftMargin: 10
                    source: Quickshell.iconPath("Lyra-dark", true)
                    Layout.preferredWidth: 25
                    Layout.preferredHeight: 25
                }

                TextField {
                    id: input
                    Layout.fillWidth: true
                    placeholderText: "Run…"
                    font.pixelSize: 18
                    font.family: Theme.fontFamily
                    color: Theme.text
                    placeholderTextColor: Theme.textDim
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.primaryText
                    focus: true

                    padding: 15

                    onTextChanged: {
                        launcher.query = text;
                        list.currentIndex = filtered.values.length > 0 ? 0 : -1;
                    }

                    background: Rectangle {
                        border.width: 0
                        color: "transparent"
                    }

                    Keys.onEscapePressed: launcher.visible = false
                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        if (event.key == Qt.Key_Up || event.key == Qt.Key_P && ctrl) {
                            event.accepted = true;
                            if (list.currentIndex > 0)
                                list.currentIndex--;
                        } else if (event.key == Qt.Key_Down || event.key == Qt.Key_N && ctrl) {
                            event.accepted = true;
                            if (list.currentIndex < list.count - 1)
                                list.currentIndex++;
                        } else if ([Qt.Key_Return, Qt.Key_Enter].includes(event.key)) {
                            event.accepted = true;
                            launcher.launchSelected();
                        } else if (event.key == Qt.Key_C && ctrl) {
                            event.accepted = true;
                            launcher.visible = false;
                        }
                    }
                }
            }

            ScriptModel {
                id: filtered
                values: {
                    const allEntries = [...DesktopEntries.applications.values];
                    const q = launcher.query.trim();

                    if (q === "") {
                        return allEntries.sort((a, b) => a.name.localeCompare(b.name));
                    } else {
                        const ql = q.toLowerCase();
                        const hits = allEntries.filter(d => d.name && (d.name.toLowerCase().includes(ql) || (d.genericName ?? "").toLowerCase().includes(ql) || (d.keywords ?? []).some(k => k.toLowerCase().includes(ql))));
                        return hits.sort((a, b) => (b.name.toLowerCase().startsWith(ql) ? 1 : 0) - (a.name.toLowerCase().startsWith(ql) ? 1 : 0));
                    }
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: filtered.values
                currentIndex: filtered.values.length > 0 ? 0 : -1
                keyNavigationWraps: true
                preferredHighlightBegin: 0
                preferredHighlightEnd: height
                highlightRangeMode: ListView.ApplyRange
                highlightMoveDuration: 80
                highlight: Rectangle {
                    radius: Theme.radiusSmall
                    color: Theme.selection
                    border.width: 1
                    border.color: Qt.alpha(Theme.primary, 0.5)
                }

                delegate: Item {
                    id: entry
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 36

                    MouseArea {
                        anchors.fill: parent
                        onClicked: list.currentIndex = entry.index
                        onDoubleClicked: launcher.launchSelected()
                    }

                    Row {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 10

                        IconImage {
                            source: Quickshell.iconPath(modelData.icon, true)
                            width: 23
                            height: 23
                        }
                        Text {
                            id: label
                            color: entry.ListView.isCurrentItem ? Theme.primary : Theme.text
                            text: modelData.name
                            font.pointSize: 13
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                Keys.onReturnPressed: launcher.launchSelected()
            }
        }
    }
}
