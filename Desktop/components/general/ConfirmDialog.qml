import QtQuick
import QtQuick.Layouts
import MainApp

Modal {
    id: dlg
    property string message
    property string confirmText: "Confirm"
    property bool danger: false
    property bool busy: false
    property string error: ""
    signal confirmed()
    dialogWidth: 420

    Text {
        text: dlg.message; textFormat: Text.StyledText
        color: Theme.foregroundMuted; wrapMode: Text.WordWrap
        font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; lineHeight: 1.3
        Layout.fillWidth: true
    }
    Text { visible: dlg.error !== ""; text: dlg.error; color: Theme.red; wrapMode: Text.WordWrap; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; Layout.fillWidth: true }

    footerItems: [
        Item { Layout.fillWidth: true },
        AppButton { text: "Cancel"; onClicked: dlg.close() },
        AppButton { text: dlg.confirmText; variant: "filled"; tone: dlg.danger ? "red" : "blue"; loading: dlg.busy; onClicked: dlg.confirmed() }
    ]
}
