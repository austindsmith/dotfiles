import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import "../config"

// Battery indicator — hides itself on machines without a laptop battery (the desktop).
Item {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev !== null && dev.isLaptopBattery && dev.isPresent
    readonly property int percent: {
        const p = dev?.percentage ?? 0;
        return Math.round(p <= 1 ? p * 100 : p);
    }
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging || dev?.state === UPowerDeviceState.FullyCharged
    readonly property color tint: charging ? Theme.green : percent <= 15 ? Theme.error : percent <= 30 ? Theme.yellow : Theme.text

    visible: present
    implicitWidth: present ? row.implicitWidth : 0
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Text {
            text: {
                if (root.charging) return "󰂄";
                const icons = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
                return icons[Math.min(10, Math.floor(root.percent / 10))];
            }
            color: root.tint
            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal + 2 }
        }
        Text {
            text: root.percent + "%"
            color: root.tint
            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal; bold: true }
        }
    }
}
