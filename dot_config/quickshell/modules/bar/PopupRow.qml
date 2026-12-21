import QtQuick
import QtQuick.Layouts
import "../../config"

// A clickable list row: icon · label (+ sublabel) · trailing text.
Rectangle {
    id: row

    property string icon
    property string label
    property string sublabel
    property string trailing
    property bool active: false
    property bool busy: false
    signal clicked

    Layout.fillWidth: true
    implicitHeight: 38
    radius: Theme.radiusSmall
    color: hover.hovered ? Theme.hover : active ? Theme.selection : "transparent"

    HoverHandler { id: hover }
    TapHandler { onTapped: row.clicked() }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        Text {
            text: row.icon
            color: row.active ? Theme.primary : Theme.textMuted
            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal + 2 }
            Layout.preferredWidth: 20
            SequentialAnimation on opacity {
                running: row.busy
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: 0.3; duration: 500 }
                NumberAnimation { to: 1; duration: 500 }
            }
        }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Text {
                text: row.label
                color: row.active ? Theme.primary : Theme.text
                elide: Text.ElideRight
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal; bold: row.active }
                Layout.fillWidth: true
            }
            Text {
                visible: row.sublabel !== ""
                text: row.sublabel
                color: Theme.textDim
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
            }
        }
        Text {
            visible: row.trailing !== ""
            text: row.trailing
            color: Theme.textDim
            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
        }
    }
}
