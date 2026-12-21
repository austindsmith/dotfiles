import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../config"

// Now-playing pill: album art + "title · artist". Click play/pause, right-click next,
// middle-click previous, scroll to switch track. Hidden when nothing is playing/paused.
Item {
    id: root
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players.find(p => p.trackTitle) ?? null
    readonly property bool active: player !== null && (player.trackTitle ?? "") !== ""

    visible: active
    implicitWidth: active ? pill.implicitWidth : 0
    implicitHeight: 22

    Rectangle {
        id: pill
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: row.implicitWidth + 16
        implicitHeight: 22
        radius: 11
        color: mouse.containsMouse ? Theme.selectionAlt : Qt.alpha(Theme.tertiary, 0.12)
        Behavior on color { ColorAnimation { duration: 150 } }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6

            ClippingRectangle {
                visible: (root.player?.trackArtUrl ?? "") !== ""
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                radius: 4
                color: "transparent"
                Image {
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    sourceSize.width: 32
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Text {
                text: root.player?.isPlaying ? "󰏤" : "󰐊"
                color: Theme.tertiary
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
            }
            Text {
                Layout.maximumWidth: 280
                elide: Text.ElideRight
                text: (root.player?.trackTitle ?? "") + ((root.player?.trackArtist ?? "") ? "  ·  " + root.player.trackArtist : "")
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall + 1 }
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: event => {
                if (!root.player) return;
                if (event.button === Qt.LeftButton && root.player.canTogglePlaying) root.player.togglePlaying();
                else if (event.button === Qt.RightButton && root.player.canGoNext) root.player.next();
                else if (event.button === Qt.MiddleButton) root.player.previous();
            }
            onWheel: event => {
                if (!root.player) return;
                event.angleDelta.y < 0 ? root.player.next() : root.player.previous();
            }
        }
    }
}
