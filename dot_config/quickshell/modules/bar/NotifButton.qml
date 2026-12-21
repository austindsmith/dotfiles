import QtQuick
import Quickshell
import "../../config"
import "../../services"

// Bell with unread count. Left: control center · right: do-not-disturb · middle: clear all
Item {
    id: root
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    BarLabel {
        id: label
        text: (Notifs.dnd ? "󰂛" : Notifs.count > 0 ? "󰂚" : "󰂜") + (Notifs.count > 0 ? " " + Notifs.count : "")
        color: Notifs.dnd ? Theme.textDim : mouse.containsMouse || Notifs.centerOpen ? Theme.primary : Notifs.count > 0 ? Theme.tertiary : Theme.textMuted
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                Notifs.setCenter(!Notifs.centerOpen);
            else if (event.button === Qt.RightButton)
                Notifs.dnd = !Notifs.dnd;
            else
                Notifs.clearAll();
        }
    }
}
