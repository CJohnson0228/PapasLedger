import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Centered dialog with header + footer (Web: ui/Modal.tsx).
// Put form content as children; buttons in `footer`.
Popup {
    id: modal
    property string title
    property alias footerItems: footerRow.data
    default property alias body: bodyCol.data
    property int dialogWidth: 520

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(dialogWidth, (parent ? parent.width : dialogWidth) - 32)
    height: Math.min(implicitHeight, (parent ? parent.height : 800) - 48)
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.6) }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 }
            NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: 180; easing.type: Easing.OutCubic }
        }
    }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 120 } }

    background: Rectangle { radius: Theme.radiusXl - 4; color: Theme.paper; border.color: Theme.border }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            Layout.leftMargin: 20; Layout.rightMargin: 12
            Text { text: modal.title; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textLg; font.weight: Font.DemiBold; Layout.fillWidth: true }
            IconButton { iconName: "x"; iconSize: 18; onClicked: modal.close() }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: bodyCol.implicitHeight + 32
            contentWidth: availableWidth
            clip: true
            ColumnLayout {
                id: bodyCol
                x: 20; y: 16
                width: parent.width - 40
                spacing: 14
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border; visible: footerRow.children.length > 0 }
        RowLayout {
            id: footerRow
            visible: children.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Layout.leftMargin: 20; Layout.rightMargin: 20
            spacing: 8
        }
    }
}
