import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../../config"

// One result row. item = { title, subtitle, icon } where icon is "img:/path",
// "glyph:X" or an icon-theme name.
Item {
    id: row

    required property var item
    property bool current: false
    signal activated
    signal hovered(point scenePos)

    readonly property string icon: item?.icon ?? ""
    readonly property bool isImage: icon.startsWith("img:")
    readonly property bool isGlyph: icon.startsWith("glyph:")
    readonly property string themeIcon: !isImage && !isGlyph && icon !== "" ? Quickshell.iconPath(icon, true) : ""

    implicitHeight: item?.subtitle ? 48 : 40

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        // Report the scene position; the launcher only follows it when the pointer really moved,
        // so a list appearing/scrolling under a resting cursor doesn't steal the selection.
        onPositionChanged: mouse => row.hovered(mapToItem(null, mouse.x, mouse.y))
        onClicked: row.activated()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 12

        Item {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30

            ClippingRectangle {
                visible: row.isImage
                anchors.fill: parent
                radius: 5
                color: Theme.surfaceContainerHighest
                Image {
                    anchors.fill: parent
                    source: row.isImage ? "file://" + row.icon.slice(4) : ""
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            IconImage {
                visible: row.themeIcon !== ""
                anchors.centerIn: parent
                implicitSize: 26
                source: row.themeIcon
            }
            Text {
                visible: row.isGlyph || (!row.isImage && row.themeIcon === "")
                anchors.centerIn: parent
                text: row.isGlyph ? row.icon.slice(6) : "󰀻"
                color: row.current ? Theme.primary : Theme.textMuted
                font { family: Theme.fontFamily; pixelSize: 20 }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                text: row.item?.title ?? ""
                color: row.current ? Theme.primary : Theme.text
                elide: Text.ElideRight
                maximumLineCount: 1
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal + 1; bold: row.current }
                Layout.fillWidth: true
            }
            Text {
                visible: text !== ""
                text: row.item?.subtitle ?? ""
                color: Theme.textDim
                elide: Text.ElideRight
                maximumLineCount: 1
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
                Layout.fillWidth: true
            }
        }
    }
}
