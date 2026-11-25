import QtQuick
import QtQuick.Layouts
import MainApp

// Floating readout. rows: [{color, label, value}]
Rectangle {
    id: tip
    property string title
    property var rows: []
    property real anchorX: 0
    property real containerWidth: 0
    x: anchorX > containerWidth - width - 20 ? anchorX - width - 14 : anchorX + 14
    y: 6
    z: 10
    width: Math.max(150, col.implicitWidth + 24)
    height: col.implicitHeight + 16
    radius: Theme.radiusSm
    color: Theme.alpha(Theme.elevated, 0.97)
    border.color: Theme.borderStrong
    ColumnLayout {
        id: col
        x: 12; y: 8
        width: tip.width - 24
        spacing: 3
        Text { text: tip.title; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
        Repeater {
            model: tip.rows
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 6
                Rectangle { width: 8; height: 8; radius: 4; color: modelData.color }
                Text { text: modelData.label; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; Layout.fillWidth: true }
                Text { text: modelData.value; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; font.weight: Font.Medium; font.features: ({ "tnum": 1 }) }
            }
        }
    }
}
