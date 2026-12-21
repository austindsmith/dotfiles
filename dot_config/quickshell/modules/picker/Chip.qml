import QtQuick
import "../../config"

Rectangle {
    id: chip
    property string label
    property bool active: false
    signal clicked
    implicitWidth: chipText.implicitWidth + 24
    implicitHeight: 32
    radius: 16
    color: active ? Theme.primary : chipMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
    Behavior on color { ColorAnimation { duration: 150 } }
    Text {
        id: chipText
        anchors.centerIn: parent
        text: chip.label
        color: chip.active ? Theme.primaryText : Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
    }
    MouseArea { id: chipMouse; anchors.fill: parent; hoverEnabled: true; onClicked: chip.clicked() }
}
