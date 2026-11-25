import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Same insight cards, with an account filter row (Web: routes/app/Reports.tsx).
ScrollView {
    id: page
    signal navigate(string page, string accountId)
    property var selected: []
    readonly property var ids: selected.length ? selected : null
    contentWidth: availableWidth
    clip: true

    function toggle(id) { selected = selected.indexOf(id) >= 0 ? selected.filter(x => x !== id) : selected.concat([id]) }

    ColumnLayout {
        width: page.availableWidth - 48; x: 24; y: 20
        spacing: 16
        Flow {
            Layout.fillWidth: true; spacing: 8
            Text { text: "Accounts"; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; height: 32; verticalAlignment: Text.AlignVCenter }
            Repeater {
                model: [{ id: "", name: "All", color: "" }].concat(Store.accounts)
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool on: modelData.id === "" ? page.selected.length === 0 : page.selected.indexOf(modelData.id) >= 0
                    width: chip.implicitWidth + 24; height: 32; radius: 16
                    color: on ? Theme.active : "transparent"
                    border.color: on ? Theme.borderStrong : Theme.border
                    Row {
                        id: chip; anchors.centerIn: parent; spacing: 6
                        Rectangle { visible: modelData.color !== ""; width: 8; height: 8; radius: 4; color: modelData.color || "transparent"; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.name; color: parent.parent.on ? Theme.foreground : Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1; font.weight: Font.Medium }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: modelData.id === "" ? page.selected = [] : page.toggle(modelData.id) }
                }
            }
        }
        GridLayout {
            Layout.fillWidth: true; columns: 2; columnSpacing: 16; rowSpacing: 16
            BalanceCard { Layout.fillWidth: true; Layout.preferredHeight: 360; accountIds: page.ids }
            CashflowCard { Layout.fillWidth: true; Layout.preferredHeight: 360; accountIds: page.ids }
            CategoryCard { Layout.fillWidth: true; Layout.preferredHeight: 360; accountIds: page.ids }
            // Budgets are either household-wide or per single account.
            BudgetCard { Layout.fillWidth: true; Layout.preferredHeight: 360; accountId: page.ids && page.ids.length === 1 ? page.ids[0] : ""
                         onManageRequested: page.navigate("budgets", "") }
        }
        Item { height: 8 }
    }
}
