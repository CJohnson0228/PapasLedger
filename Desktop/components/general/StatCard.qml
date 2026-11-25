import QtQuick
import QtQuick.Layouts
import MainApp

// KPI tile (Web: components/ui/StatCard.tsx).
Paper {
    id: tile
    property string label
    property string iconName
    property color accent: Theme.blue
    property string value
    property string delta: ""
    property bool deltaPositive: true
    property string footnote: ""

    implicitHeight: 118
    clip: true

    // Faint accent glow in the corner, as in the demo.
    Rectangle {
        width: 180; height: 180; radius: 90
        x: parent.width - 110; y: parent.height - 70
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.alpha(tile.accent, 0.13) }
            GradientStop { position: 0.7; color: "transparent" }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spaceLg
        spacing: 0
        RowLayout {
            spacing: Theme.spaceSm
            Rectangle {
                width: 24; height: 24; radius: Theme.radiusSm; color: Theme.elevated
                Icon { anchors.centerIn: parent; name: tile.iconName; size: 14; color: tile.accent }
            }
            Text { text: tile.label; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
        }
        Item { Layout.fillHeight: true }
        RowLayout {
            spacing: Theme.spaceSm
            Text { text: tile.value; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: 24; font.weight: Font.DemiBold
                   font.features: ({ "tnum": 1 }) }
            Row {
                visible: tile.delta !== ""
                spacing: 2
                Layout.alignment: Qt.AlignVCenter
                Icon { name: tile.deltaPositive ? "arrow-up-right" : "arrow-down-right"; size: 13; color: tile.deltaPositive ? Theme.green : Theme.red; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: tile.delta
                    color: tile.deltaPositive ? Theme.green : Theme.red
                    font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1; font.weight: Font.Medium
                }
            }
        }
        Text {
            visible: tile.footnote !== ""
            text: tile.footnote.toUpperCase()
            color: Theme.foregroundSubtle
            font.family: Theme.fontFamilySans; font.pixelSize: 10; font.letterSpacing: 0.5
            Layout.topMargin: 4
            elide: Text.ElideRight; Layout.fillWidth: true
        }
    }
}
