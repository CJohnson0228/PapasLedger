import QtQuick
import QtQuick.Controls.Basic
import MainApp

// Styled ComboBox. Use model of {value, text} objects with textRole/valueRole.
ComboBox {
    id: control
    implicitHeight: 40
    font.family: Theme.fontFamilySans
    font.pixelSize: Theme.textSm + 1
    textRole: "text"
    valueRole: "value"
    opacity: enabled ? 1 : 0.5

    function selectValue(v) { currentIndex = Math.max(0, indexOfValue(v)) }

    background: Rectangle {
        radius: Theme.radiusSm
        color: Theme.elevated
        border.width: 1
        border.color: control.activeFocus || control.popup.visible ? Theme.blue : Theme.borderStrong
    }
    contentItem: Text {
        leftPadding: 12; rightPadding: 32
        text: control.displayText
        color: Theme.foreground
        font: control.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Icon { name: "chevron-down"; size: 16; x: control.width - width - 10; y: (control.height - height) / 2 }
    delegate: ItemDelegate {
        required property var modelData
        required property int index
        width: ListView.view.width
        height: 34
        highlighted: control.highlightedIndex === index
        contentItem: Text {
            text: modelData[control.textRole]
            color: Theme.foreground
            font: control.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle { radius: Theme.radiusSm - 2; color: highlighted ? Theme.active : "transparent" }
    }
    popup: Popup {
        y: control.height + 4
        width: control.width
        implicitHeight: Math.min(contentItem.implicitHeight + 8, 320)
        padding: 4
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }
        background: Rectangle { radius: Theme.radiusSm; color: Theme.elevated; border.color: Theme.borderStrong }
    }
}
