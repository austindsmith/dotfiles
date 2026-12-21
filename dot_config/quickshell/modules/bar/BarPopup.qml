import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../config"

// Card that drops down under a bar item. Children go into a ColumnLayout.
PopupWindow {
    id: popup

    required property Item owner
    property int popupWidth: 320
    property real closedAt: 0
    default property alias content: column.data

    function open() {
        if (Date.now() - closedAt < 250)
            return; // the click that cleared the grab
        visible = true;
        grab.active = true;
    }
    function close() {
        if (!visible)
            return;
        grab.active = false;
        visible = false;
        closedAt = Date.now();
    }
    function toggle() {
        visible ? close() : open();
    }

    visible: false
    color: "transparent"
    implicitWidth: popupWidth
    implicitHeight: column.implicitHeight + 28

    anchor {
        item: popup.owner
        rect.y: popup.owner.height + 12
        rect.x: popup.owner.width / 2 - popup.popupWidth / 2
    }

    HyprlandFocusGrab {
        id: grab
        windows: [popup]
        onCleared: popup.close()
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.surfaceContainer
        border.color: Theme.outlineVariant
        border.width: 1

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: 14
            spacing: 6
        }
    }
}
