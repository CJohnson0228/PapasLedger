import QtQuick
import MainApp

// Category pill: tinted background, icon + name. `maxWidth` caps it (name elides).
Rectangle {
    id: badge
    property string name: ""
    property string iconName: "tag"
    property color tint: Theme.foregroundMuted
    property real maxWidth: 160
    readonly property real textW: Math.min(metrics.advanceWidth + 1, maxWidth - 35)

    implicitWidth: name ? textW + 35 : uncategorized.implicitWidth
    implicitHeight: 22
    radius: 11
    color: name ? Theme.alpha(tint, 0.12) : "transparent"

    TextMetrics { id: metrics; text: badge.name; font: label.font }

    Icon { visible: badge.name !== ""; name: badge.iconName; size: 12; color: badge.tint; x: 8; anchors.verticalCenter: parent.verticalCenter }
    Text {
        id: label
        visible: badge.name !== ""
        x: 25; width: badge.textW
        anchors.verticalCenter: parent.verticalCenter
        text: badge.name; elide: Text.ElideRight
        color: badge.tint
        font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1; font.weight: Font.Medium
    }
    Text {
        id: uncategorized; visible: badge.name === ""; text: "Uncategorized"; color: Theme.foregroundSubtle
        font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; anchors.verticalCenter: parent.verticalCenter
    }
}
