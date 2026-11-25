import QtQuick
import QtQuick.Layouts
import MainApp

// Top bar: page title.
Rectangle {
    property string title
    height: 64
    color: Theme.background
    Rectangle {
        anchors.bottom: parent.bottom;
        width: parent.width;
        height: 1;
        color: Theme.border
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter; x: 24
        text: parent.title; color: Theme.foreground
        font.family: Theme.fontFamilySans;
        font.pixelSize: Theme.textLg + 2;
        font.weight: Font.DemiBold
    }
}
