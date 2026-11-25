import QtQuick
import MainApp

// ‹ November 2026 › — value is the first of a month (ISO).
Row {
    id: stepper
    property string month: Fmt.monthStart(Fmt.today())
    readonly property bool isCurrent: month === Fmt.monthStart(Fmt.today())
    spacing: 2
    IconButton { iconName: "chevron-left"; iconSize: 14; onClicked: stepper.month = Fmt.addMonths(stepper.month, -1) }
    Text {
        width: 112; height: 28
        text: Fmt.monthLong(stepper.month)
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1
    }
    IconButton { iconName: "chevron-right"; iconSize: 14; enabled: !stepper.isCurrent; onClicked: stepper.month = Fmt.addMonths(stepper.month, 1) }
}
