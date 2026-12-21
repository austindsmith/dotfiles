import QtQuick
import QtQuick.Layouts
import "../../config"

// Month view. Wheel or ‹ › to change month, click the title to jump back to today.
ColumnLayout {
    id: cal

    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()
    readonly property date first: new Date(year, month, 1)
    // Monday-first offset of the 1st.
    readonly property int offset: (first.getDay() + 6) % 7

    function shift(n) {
        const d = new Date(year, month + n, 1);
        year = d.getFullYear();
        month = d.getMonth();
    }
    function reset() {
        today = new Date();
        year = today.getFullYear();
        month = today.getMonth();
    }

    spacing: 6

    Timer {
        // Keep "today" right across midnight.
        interval: 60000
        running: true
        repeat: true
        onTriggered: cal.today = new Date()
    }

    WheelHandler {
        onWheel: event => cal.shift(event.angleDelta.y > 0 ? -1 : 1)
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            text: Qt.formatDate(cal.first, "MMMM yyyy")
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeLarge; bold: true }
            Layout.fillWidth: true
            TapHandler { onTapped: cal.reset() }
        }
        Repeater {
            model: [["󰅁", -1], ["󰅂", 1]]
            Text {
                required property var modelData
                text: modelData[0]
                color: navHover.hovered ? Theme.primary : Theme.textMuted
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeLarge }
                Layout.leftMargin: 8
                HoverHandler { id: navHover }
                TapHandler { onTapped: cal.shift(modelData[1]) }
            }
        }
    }

    GridLayout {
        columns: 7
        rowSpacing: 2
        columnSpacing: 2
        Layout.fillWidth: true

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Text {
                required property string modelData
                required property int index
                text: modelData
                color: index >= 5 ? Theme.tertiary : Theme.textDim
                horizontalAlignment: Text.AlignHCenter
                font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall; bold: true }
                Layout.fillWidth: true
            }
        }

        Repeater {
            model: 42
            Rectangle {
                required property int index
                readonly property date day: new Date(cal.year, cal.month, 1 - cal.offset + index)
                readonly property bool inMonth: day.getMonth() === cal.month
                readonly property bool isToday: day.toDateString() === cal.today.toDateString()

                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: height / 2
                color: isToday ? Theme.primary : dayHover.hovered && inMonth ? Theme.hover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: parent.day.getDate()
                    color: parent.isToday ? Theme.primaryText : parent.inMonth ? Theme.text : Qt.alpha(Theme.textDim, 0.5)
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal; bold: parent.isToday }
                }
                HoverHandler { id: dayHover }
            }
        }
    }
}
