import QtQuick
import QtQuick.Layouts
import MainApp

// Label above a control, optional hint below (Web: ui/Field.tsx).
ColumnLayout {
    property string label
    property string hint: ""
    default property alias control: holder.data
    spacing: 6
    Text { text: parent.label; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1; font.weight: Font.Medium }
    Item {
        id: holder
        Layout.fillWidth: true
        implicitHeight: children.length ? children[0].implicitHeight : 0
        onWidthChanged: if (children.length) children[0].width = width
        onChildrenChanged: if (children.length) children[0].width = width
    }
    Text {
        visible: parent.hint !== ""
        text: parent.hint; color: Theme.foregroundSubtle
        font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs
        wrapMode: Text.WordWrap; Layout.fillWidth: true
    }
}
