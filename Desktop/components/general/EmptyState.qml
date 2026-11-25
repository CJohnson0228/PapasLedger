import QtQuick
import QtQuick.Layouts
import MainApp

ColumnLayout {
    property string iconName: "info"
    property string title
    property string message: ""
    spacing: 8
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        width: 40; height: 40; radius: 20; color: Theme.elevated
        Icon { anchors.centerIn: parent; name: parent.parent.iconName; size: 18; color: Theme.foregroundSubtle }
    }
    Text { Layout.alignment: Qt.AlignHCenter; text: parent.title; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.Medium }
    Text {
        visible: parent.message !== ""
        Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 360
        text: parent.message; color: Theme.foregroundMuted; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
        font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm
    }
}
