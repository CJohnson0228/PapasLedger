import QtQuick
import MainApp

// Budget progress: category color while healthy, orange from 85%, red when over.
Rectangle {
    property real pct: 0
    property color barColor: Theme.blue
    implicitHeight: 8
    radius: height / 2
    color: Theme.elevated
    clip: true
    Rectangle {
        height: parent.height; radius: parent.radius
        width: parent.width * Math.max(0, Math.min(parent.pct, 100)) / 100
        color: parent.pct > 100 ? Theme.red : parent.pct >= 85 ? Theme.orange : parent.barColor
        Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    }
}
