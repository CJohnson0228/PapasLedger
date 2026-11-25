import QtQuick
import MainApp

// "Monthly | Weekly | Yearly" pill switch. options: [{value, label}]
Rectangle {
    id: seg
    property var options: []
    property string value: ""
    signal activated(string value)

    implicitWidth: row.implicitWidth + 4
    implicitHeight: 28
    radius: Theme.radiusSm
    color: Theme.elevated
    border.color: Theme.border

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 0
        Repeater {
            model: seg.options
            delegate: Rectangle {
                required property var modelData
                readonly property bool on: modelData.value === seg.value
                width: lbl.implicitWidth + 20; height: 24; radius: 5
                color: on ? Theme.active : "transparent"
                border.color: on ? Theme.borderStrong : "transparent"
                Text {
                    id: lbl; anchors.centerIn: parent; text: modelData.label
                    color: parent.on || ma.containsMouse ? Theme.foreground : Theme.foregroundMuted
                    font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; font.weight: Font.Medium
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { seg.value = modelData.value; seg.activated(modelData.value) } }
            }
        }
    }
}
