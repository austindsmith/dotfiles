import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "../../config"

// Network status + Wi-Fi menu (NetworkManager via Quickshell.Networking).
// Left click: menu · right click: nm-connection-editor
Item {
    id: root

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: (wifi?.networks.values ?? []).filter(n => n.name !== "")
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
    readonly property var activeWifi: networks.find(n => n.connected) ?? null
    property string wired: ""   // name of the active wired connection, from nmcli
    property var pskTarget: null

    function signalIcon(s) {
        return s > 0.75 ? "󰤨" : s > 0.5 ? "󰤥" : s > 0.25 ? "󰤢" : "󰤟";
    }

    readonly property string icon: activeWifi ? signalIcon(activeWifi.signalStrength)
        : wired !== "" ? "󰈀"
        : Networking.wifiEnabled && wifi ? "󰤯" : "󰤮"

    function toggleMenu() {
        popup.toggle();
    }

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Process {
        id: nmcli
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.split("\n").find(l => l.startsWith("ethernet:connected:"));
                root.wired = line ? line.split(":").slice(2).join(":") : "";
            }
        }
    }
    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: nmcli.running = true
    }
    Connections {
        target: Networking
        function onConnectivityChanged() { nmcli.running = true; }
    }

    BarLabel {
        id: label
        text: root.icon
        color: mouse.containsMouse || popup.visible ? Theme.primary : Theme.textMuted
        font.pixelSize: Theme.fontSizeNormal + 2
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                Quickshell.execDetached(["nm-connection-editor"]);
            else
                popup.toggle();
        }
    }

    BarPopup {
        id: popup
        owner: root
        popupWidth: 320

        onVisibleChanged: {
            if (root.wifi)
                root.wifi.scannerEnabled = visible;
            if (!visible)
                root.pskTarget = null;
            nmcli.running = true;
        }

        PopupHeader {
            title: "Network"
            checked: Networking.wifiEnabled
            switchVisible: root.wifi !== null
            onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
        }

        PopupRow {
            visible: root.wired !== ""
            icon: "󰈀"
            label: root.wired
            sublabel: "Wired"
            active: true
        }

        Text {
            visible: root.wifi === null && root.wired === ""
            text: "No network devices"
            color: Theme.textDim
            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
        }

        Flickable {
            visible: Networking.wifiEnabled && root.networks.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(netColumn.implicitHeight, 340)
            contentHeight: netColumn.implicitHeight
            clip: true

            ColumnLayout {
                id: netColumn
                width: parent.width
                spacing: 2

                Repeater {
                    model: root.networks
                    ColumnLayout {
                        id: netItem
                        required property var modelData
                        readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
                        Layout.fillWidth: true
                        spacing: 4

                        PopupRow {
                            icon: root.signalIcon(netItem.modelData.signalStrength)
                            label: netItem.modelData.name
                            sublabel: netItem.modelData.connected ? "Connected" : netItem.modelData.known ? "Saved" : ""
                            trailing: netItem.secured ? "󰌾" : ""
                            active: netItem.modelData.connected
                            busy: netItem.modelData.stateChanging
                            onClicked: {
                                const n = netItem.modelData;
                                if (n.connected)
                                    n.disconnect();
                                else if (n.known || !netItem.secured)
                                    n.connect();
                                else
                                    root.pskTarget = root.pskTarget === n ? null : n;
                            }
                        }

                        Rectangle {
                            visible: root.pskTarget === netItem.modelData
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            implicitHeight: 34
                            radius: Theme.radiusSmall
                            color: Theme.surfaceContainerHighest
                            border.width: 1
                            border.color: psk.activeFocus ? Theme.primary : "transparent"

                            TextInput {
                                id: psk
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                color: Theme.text
                                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
                                onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                                onAccepted: {
                                    netItem.modelData.connectWithPsk(text);
                                    root.pskTarget = null;
                                }
                                Keys.onEscapePressed: root.pskTarget = null
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: psk.text === ""
                                    text: "Password, then Enter"
                                    color: Theme.textDim
                                    font: psk.font
                                }
                            }
                        }
                    }
                }
            }
        }

        PopupRow {
            icon: "󰒓"
            label: "Connection settings"
            onClicked: {
                popup.close();
                Quickshell.execDetached(["nm-connection-editor"]);
            }
        }
    }
}
