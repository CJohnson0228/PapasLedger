import QtQuick
import MainApp

// Status strip: connection state + which server this build talks to.
Rectangle {
    height: 26
    color: Theme.surface
    Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Theme.border }
    Row {
        anchors.verticalCenter: parent.verticalCenter;
        x: 16;
        spacing: 8
        Rectangle {
            width: 7;
            height: 7;
            radius: 4;
            anchors.verticalCenter: parent.verticalCenter;
            color: Supabase.online ? Theme.green : Theme.orange
        }
        Text {
            text: Supabase.online ? "Synced" : "Offline — changes can’t be saved until the connection returns"
            color: Theme.foregroundSubtle;
            font.family: Theme.fontFamilySans;
            font.pixelSize: Theme.textXs - 1
        }
    }
    Text {
        anchors.right: parent.right;
        anchors.rightMargin: 16;
        anchors.verticalCenter: parent.verticalCenter
        text: Supabase.serverUrl;
        color: Theme.foregroundSubtle;
        font.family: Theme.fontFamilySans;
        font.pixelSize: Theme.textXs - 1
    }
}
