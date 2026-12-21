import QtQuick
import QtQuick.Layouts
import "../../config"

// Popup title with an on/off switch.
RowLayout {
    id: header
    property string title
    property bool checked: false
    property bool switchVisible: true
    signal toggled

    Layout.fillWidth: true
    Layout.bottomMargin: 4

    Text {
        text: header.title
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeLarge; bold: true }
        Layout.fillWidth: true
    }
    Rectangle {
        visible: header.switchVisible
        implicitWidth: 40
        implicitHeight: 22
        radius: 11
        color: header.checked ? Theme.primary : Theme.surfaceContainerHighest
        Behavior on color { ColorAnimation { duration: 150 } }
        Rectangle {
            width: 16
            height: 16
            radius: 8
            y: 3
            x: header.checked ? parent.width - width - 3 : 3
            color: header.checked ? Theme.primaryText : Theme.outline
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
        TapHandler { onTapped: header.toggled() }
    }
}
