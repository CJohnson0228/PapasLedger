import QtQuick
import QtQuick.Controls.Basic
import MainApp

// Small square icon-only button (row actions, steppers, close buttons).
AbstractButton {
    id: control
    property string iconName: "x"
    property int iconSize: 15
    property color hoverColor: Theme.foreground
    property color hoverBackground: Theme.active
    property string tip: ""
    implicitWidth: 28
    implicitHeight: 28
    hoverEnabled: true
    opacity: enabled ? 1 : 0.3
    ToolTip.visible: tip !== "" && hovered
    ToolTip.text: tip
    ToolTip.delay: 600
    background: Rectangle { radius: Theme.radiusSm; color: control.hovered ? control.hoverBackground : "transparent" }
    contentItem: Item {
        Icon { anchors.centerIn: parent; name: control.iconName; size: control.iconSize
               color: control.hovered ? control.hoverColor : Theme.foregroundMuted }
    }
}
