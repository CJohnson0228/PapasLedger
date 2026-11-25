import QtQuick
import QtQuick.Controls.impl
import MainApp

// Lucide icon by name (same names as the web app; see theme/tokens.json).
Item {
    id: root
    property string name: "tag"
    property int size: 16
    property color color: Theme.foregroundMuted
    implicitWidth: size
    implicitHeight: size
    IconImage {
        anchors.fill: parent
        source: Theme.icon(root.name || "tag")
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        color: root.color
    }
}
