import QtQuick
import MainApp

// items: [{label, color}]
Flow {
    property var items: []
    spacing: 12
    Repeater {
        model: parent.items
        delegate: Row {
            required property var modelData
            spacing: 6
            Rectangle { width: 8; height: 8; radius: 2; color: modelData.color; anchors.verticalCenter: parent.verticalCenter }
            Text { text: modelData.label; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
        }
    }
}
