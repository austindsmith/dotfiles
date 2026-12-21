import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../../config"
import "../../services"

// One notification. `popup: true` adds an auto-dismiss timer (paused on hover).
Rectangle {
    id: card

    required property var notif
    property bool popup: false

    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property string iconSource: {
        const img = notif?.image ?? "";
        if (img !== "")
            return img;
        const icon = notif?.appIcon ?? "";
        if (icon === "")
            return "";
        if (icon.startsWith("/") || icon.includes("://"))
            return icon.startsWith("/") ? "file://" + icon : icon;
        return Quickshell.iconPath(icon, true);
    }
    readonly property var defaultAction: (notif?.actions ?? []).find(a => a.identifier === "default") ?? null
    readonly property var buttons: (notif?.actions ?? []).filter(a => a.identifier !== "default")

    implicitHeight: body.implicitHeight + 24
    radius: Theme.radius
    color: hover.hovered ? Theme.surfaceContainerHigh : Theme.surfaceContainer
    border.width: 1
    border.color: critical ? Theme.error : Qt.alpha(Theme.outlineVariant, 0.7)
    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: hover }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: {
            if (card.defaultAction) {
                card.defaultAction.invoke();
            } else if (card.popup) {
                Notifs.dismissPopup(card.notif);
                return;
            }
            if (card.notif && !card.notif.resident)
                card.notif.dismiss();
        }
    }
    TapHandler {
        acceptedButtons: Qt.MiddleButton | Qt.RightButton
        onTapped: card.notif?.dismiss()
    }

    Timer {
        running: card.popup && !card.critical && !hover.hovered
        interval: (card.notif?.expireTimeout ?? 0) > 0 ? card.notif.expireTimeout * 1000 : 6000
        onTriggered: Notifs.timeoutPopup(card.notif)
    }

    RowLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 12

        ClippingRectangle {
            visible: card.iconSource !== ""
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignTop
            radius: Theme.radiusSmall
            color: "transparent"
            Image {
                anchors.fill: parent
                source: card.iconSource
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(80, 80)
                asynchronous: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: card.notif?.appName || "Notification"
                    color: card.critical ? Theme.error : Theme.primary
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall; bold: true }
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    readonly property var t: Notifs.times[card.notif?.id]
                    visible: t !== undefined
                    text: t ? Qt.formatTime(t, "hh:mm") : ""
                    color: Theme.textDim
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
                }
                Text {
                    text: "󰅖"
                    color: closeHover.hovered ? Theme.error : Theme.textDim
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
                    HoverHandler { id: closeHover }
                    TapHandler { onTapped: card.notif?.dismiss() }
                }
            }

            Text {
                text: card.notif?.summary ?? ""
                visible: text !== ""
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal; bold: true }
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                text: card.notif?.body ?? ""
                visible: text !== ""
                color: Theme.textMuted
                textFormat: Text.StyledText
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall + 1 }
                wrapMode: Text.Wrap
                maximumLineCount: card.popup ? 4 : 8
                elide: Text.ElideRight
                linkColor: Theme.primary
                onLinkActivated: link => Qt.openUrlExternally(link)
                Layout.fillWidth: true
            }

            Flow {
                visible: card.buttons.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 6
                Repeater {
                    model: card.buttons
                    Rectangle {
                        required property var modelData
                        implicitWidth: actionText.implicitWidth + 20
                        implicitHeight: 26
                        radius: 13
                        color: actionHover.hovered ? Theme.primary : Theme.surfaceContainerHighest
                        Text {
                            id: actionText
                            anchors.centerIn: parent
                            text: modelData.text
                            color: actionHover.hovered ? Theme.primaryText : Theme.text
                            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
                        }
                        HoverHandler { id: actionHover }
                        TapHandler { onTapped: modelData.invoke() }
                    }
                }
            }
        }
    }
}
