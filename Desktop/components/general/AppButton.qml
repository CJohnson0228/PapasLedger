import QtQuick
import QtQuick.Controls.Basic
import MainApp

// Mirrors Web/src/components/global/Button.tsx: variant (filled|outlined|ghost)
// x color (neutral|blue|green|red|orange|yellow|purple) x size (sm|md).
Button {
    id: control
    property string variant: "ghost"
    property string tone: "neutral"
    property string size: "md"
    property string iconName: ""
    property bool loading: false

    readonly property color toneColor: ({
        neutral: Theme.foreground, blue: Theme.blue, green: Theme.green, red: Theme.red,
        orange: Theme.orange, yellow: Theme.yellow, purple: Theme.purple })[tone]
    readonly property color fg: variant === "filled"
        ? (tone === "neutral" ? Theme.foreground : (tone === "blue" || tone === "purple" ? Theme.foreground : Theme.background))
        : (tone === "neutral" ? (hovered ? Theme.foreground : Theme.foregroundMuted) : toneColor)

    enabled: !loading
    implicitHeight: size === "sm" ? 32 : 40
    implicitWidth: Math.max(implicitHeight, row.implicitWidth + (text ? (size === "sm" ? 24 : 32) : 16))
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    opacity: enabled ? 1 : 0.45

    background: Rectangle {
        radius: Theme.radiusSm
        color: control.variant === "filled"
            ? (control.tone === "neutral" ? (control.hovered ? Theme.active : Theme.elevated)
                                          : Qt.lighter(control.toneColor, control.hovered ? 1.1 : 1.0))
            : (control.hovered ? (control.tone === "neutral" ? Theme.elevated : Theme.alpha(control.toneColor, 0.1)) : "transparent")
        border.width: control.variant === "outlined" || (control.variant === "filled" && control.tone === "neutral") ? 1 : 0
        border.color: control.tone === "neutral" ? Theme.borderStrong : Theme.alpha(control.toneColor, 0.6)
        scale: control.down ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {
            anchors.fill: parent; anchors.margins: -3; radius: parent.radius + 3
            color: "transparent"; border.color: Theme.alpha(Theme.blue, 0.5); border.width: 2
            visible: control.visualFocus
        }
    }

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        Row {
            id: row
            anchors.centerIn: parent
            spacing: control.size === "sm" ? 6 : 8
            Icon {
                visible: control.iconName !== ""
                name: control.loading ? "circle" : control.iconName
                size: control.size === "sm" ? 14 : 16
                color: control.fg
                anchors.verticalCenter: parent.verticalCenter
                RotationAnimation on rotation { running: control.loading; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
            }
            Text {
                visible: control.text !== ""
                text: control.text
                color: control.fg
                font.family: Theme.fontFamilySans
                font.pixelSize: control.size === "sm" ? Theme.textXs + 1 : Theme.textSm + 1
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
