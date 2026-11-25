import QtQuick
import QtQuick.Layouts
import MainApp

// The demo's card (Web: components/ui/Panel.tsx): header with icon + title and
// an actions slot, then content. Put children in `content` (default property).
Paper {
    id: card
    property string title: ""
    property string iconName: ""
    property alias actions: actionsRow.data
    default property alias content: body.data
    property int padding: Theme.spaceLg
    property bool flushBody: false

    implicitWidth: 320
    implicitHeight: 240  // callers size cards explicitly (Layout.preferredHeight)

    RowLayout {
        id: header
        visible: card.title !== "" || actionsRow.children.length > 0
        x: card.padding; y: 0
        width: card.width - card.padding * 2
        height: visible ? 48 : 0
        spacing: Theme.spaceSm
        Icon { visible: card.iconName !== ""; name: card.iconName; size: 15 }
        Text {
            text: card.title
            color: Theme.foreground
            font.family: Theme.fontFamilySans; font.pixelSize: Theme.textMd; font.weight: Font.Medium
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Row { id: actionsRow; spacing: 6; Layout.alignment: Qt.AlignVCenter }
    }

    Item {
        id: body
        x: card.flushBody ? 0 : card.padding
        y: header.visible ? header.height : card.padding
        width: card.width - x * 2
        height: card.height - y - (card.flushBody ? Theme.spaceSm : card.padding)
    }
}
