import QtQuick
import QtQuick.Controls.Basic
import MainApp

// Underlined, floating-label input for the welcome/auth card
// (Web: components/global/TextInput.tsx). In-app forms use AppTextField.
Item {
    id: root
    property alias text: input.text
    property alias echoMode: input.echoMode
    property alias inputMethodHints: input.inputMethodHints
    property string label
    signal accepted()

    function forceActiveFocus() { input.forceActiveFocus() }

    implicitHeight: 40 + 40   // field + the m-5 margin above and below
    implicitWidth: 200

    readonly property bool floated: input.activeFocus || input.text !== ""

    TextField {
        id: input
        x: 20; y: 20
        width: root.width - 40
        height: 40
        padding: 10
        placeholderText: root.label
        placeholderTextColor: Theme.foregroundMuted
        color: Theme.foreground
        selectionColor: Theme.alpha(Theme.blue, 0.4)
        selectedTextColor: Theme.foreground
        font.family: Theme.fontFamilySans
        font.pixelSize: Theme.textMd
        onAccepted: root.accepted()
        background: Item {
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.foregroundMuted }
            Rectangle {
                anchors.bottom: parent.bottom
                height: 1
                width: input.activeFocus ? parent.width : 0
                color: Theme.blue
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }
    }

    // Floating label: invisible until focused or filled, then rides above the line.
    Text {
        x: input.x
        y: root.floated ? input.y - 20 : input.y
        text: root.label
        color: input.activeFocus ? Theme.blue : Theme.foregroundMuted
        opacity: root.floated ? 1 : 0
        font.family: Theme.fontFamilySans
        font.pixelSize: root.floated ? Theme.textXs + 1 : Theme.textMd
        Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 300 } }
        Behavior on font.pixelSize { NumberAnimation { duration: 300 } }
        Behavior on color { ColorAnimation { duration: 300 } }
    }
}
