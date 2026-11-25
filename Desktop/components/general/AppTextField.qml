import QtQuick
import QtQuick.Controls.Basic
import MainApp

TextField {
    id: control
    implicitHeight: 40
    color: Theme.foreground
    placeholderTextColor: Theme.foregroundSubtle
    selectionColor: Theme.alpha(Theme.blue, 0.4)
    selectedTextColor: Theme.foreground
    font.family: Theme.fontFamilySans
    font.pixelSize: Theme.textSm + 1
    leftPadding: 12; rightPadding: 12
    opacity: enabled ? 1 : 0.5
    background: Rectangle {
        radius: Theme.radiusSm
        color: Theme.elevated
        border.width: 1
        border.color: control.activeFocus ? Theme.blue : Theme.borderStrong
        Rectangle {
            anchors.fill: parent; anchors.margins: -3; radius: parent.radius + 3
            color: "transparent"; border.width: 2; border.color: Theme.alpha(Theme.blue, 0.25)
            visible: control.activeFocus
        }
    }
}
