import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Date input: type M/D/YYYY or pick from a calendar. `value` is ISO YYYY-MM-DD.
AppTextField {
    id: field
    property string value: Fmt.today()
    readonly property bool valid: Fmt.parseUserDate(text) !== ""
    rightPadding: 36
    text: Fmt.date(value)
    placeholderText: "M/D/YYYY"
    onEditingFinished: { const iso = Fmt.parseUserDate(text); if (iso) value = iso; else text = Fmt.date(value) }
    onValueChanged: if (!activeFocus) text = Fmt.date(value)

    function openPicker() { cal.shown = Fmt.parseISO(field.value); picker.open() }

    IconButton {
        iconName: "calendar"
        anchors.right: parent.right; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        onClicked: field.openPicker()
    }

    Popup {
        id: picker
        y: field.height + 4
        width: 280
        padding: 10
        background: Rectangle { radius: Theme.radiusMd; color: Theme.elevated; border.color: Theme.borderStrong }
        contentItem: ColumnLayout {
            id: cal
            property date shown: new Date()
            spacing: 6
            RowLayout {
                IconButton { iconName: "chevron-left"; onClicked: cal.shown = new Date(cal.shown.getFullYear(), cal.shown.getMonth() - 1, 1) }
                Text {
                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                    text: Fmt.monthNames[cal.shown.getMonth()] + " " + cal.shown.getFullYear()
                    color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; font.weight: Font.Medium
                }
                IconButton { iconName: "chevron-right"; onClicked: cal.shown = new Date(cal.shown.getFullYear(), cal.shown.getMonth() + 1, 1) }
            }
            // Plain 7x6 grid (Sunday first). Qt's MonthGrid/DayOfWeekRow don't size
            // themselves inside a Popup, so the dates collapsed to nothing.
            readonly property int cellW: Math.floor((picker.width - picker.leftPadding - picker.rightPadding) / 7)
            readonly property date gridStart: {
                const first = new Date(shown.getFullYear(), shown.getMonth(), 1)
                return new Date(first.getFullYear(), first.getMonth(), 1 - first.getDay())
            }
            Row {
                Repeater {
                    model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                    Text {
                        required property string modelData
                        width: cal.cellW; height: 20
                        text: modelData; color: Theme.foregroundSubtle
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs
                    }
                }
            }
            Grid {
                columns: 7
                Repeater {
                    model: 42
                    Rectangle {
                        required property int index
                        readonly property date day: new Date(cal.gridStart.getFullYear(), cal.gridStart.getMonth(), cal.gridStart.getDate() + index)
                        readonly property string iso: Fmt.toISO(day)
                        readonly property bool selected: iso === field.value
                        readonly property bool inMonth: day.getMonth() === cal.shown.getMonth()
                        width: cal.cellW; height: 32; radius: Theme.radiusSm
                        color: selected ? Theme.blue : ma.containsMouse ? Theme.active : "transparent"
                        Text {
                            anchors.centerIn: parent; text: parent.day.getDate()
                            color: parent.selected || parent.inMonth ? Theme.foreground : Theme.foregroundSubtle
                            font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm
                            font.weight: parent.iso === Fmt.today() ? Font.Bold : Font.Normal
                        }
                        MouseArea {
                            id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { field.value = parent.iso; field.text = Fmt.date(field.value); picker.close() }
                        }
                    }
                }
            }
        }
    }
}
