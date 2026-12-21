import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import "../../config"

// Bluetooth status + device menu (BlueZ via Quickshell.Bluetooth). Hidden without an adapter.
// Left click: menu · right click: blueman-manager
Item {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? [])
        .filter(d => d.paired || d.connected || (d.name !== "" && d.name !== d.address.replace(/:/g, "-")))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
    readonly property int connectedCount: devices.filter(d => d.connected).length

    function deviceIcon(d) {
        const i = d.icon ?? "";
        if (i.includes("headset") || i.includes("headphone")) return "󰋋";
        if (i.includes("audio")) return "󰓃";
        if (i.includes("mouse")) return "󰍽";
        if (i.includes("keyboard")) return "󰌌";
        if (i.includes("phone")) return "󰏲";
        if (i.includes("gaming") || i.includes("joystick")) return "󰊴";
        return "󰂯";
    }

    visible: adapter !== null
    function toggleMenu() {
        popup.toggle();
    }

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    BarLabel {
        id: label
        text: !root.adapter?.enabled ? "󰂲" : root.connectedCount > 0 ? "󰂱" : "󰂯"
        color: mouse.containsMouse || popup.visible ? Theme.primary : root.connectedCount > 0 ? Theme.blue : Theme.textMuted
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
                Quickshell.execDetached(["blueman-manager"]);
            else
                popup.toggle();
        }
    }

    BarPopup {
        id: popup
        owner: root
        popupWidth: 320

        onVisibleChanged: if (!visible && root.adapter) root.adapter.discovering = false

        PopupHeader {
            title: "Bluetooth"
            checked: root.adapter?.enabled ?? false
            onToggled: root.adapter.enabled = !root.adapter.enabled
        }

        Flickable {
            visible: (root.adapter?.enabled ?? false) && root.devices.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(devColumn.implicitHeight, 340)
            contentHeight: devColumn.implicitHeight
            clip: true

            ColumnLayout {
                id: devColumn
                width: parent.width
                spacing: 2
                Repeater {
                    model: root.devices
                    PopupRow {
                        required property var modelData
                        icon: root.deviceIcon(modelData)
                        label: modelData.name || modelData.deviceName
                        sublabel: modelData.connected ? "Connected" : modelData.pairing ? "Pairing…" : modelData.paired ? "Paired" : ""
                        trailing: modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                        active: modelData.connected
                        busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
                        onClicked: {
                            if (modelData.connected)
                                modelData.disconnect();
                            else if (modelData.paired)
                                modelData.connect();
                            else
                                modelData.pair();
                        }
                    }
                }
            }
        }

        PopupRow {
            visible: root.adapter?.enabled ?? false
            icon: "󰑐"
            label: root.adapter?.discovering ? "Scanning…" : "Scan for devices"
            busy: root.adapter?.discovering ?? false
            onClicked: root.adapter.discovering = !root.adapter.discovering
        }

        PopupRow {
            icon: "󰒓"
            label: "Bluetooth settings"
            onClicked: {
                popup.close();
                Quickshell.execDetached(["blueman-manager"]);
            }
        }
    }
}
