import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// One account: Ledger | Insights | Register notes (Web: routes/app/AccountPage.tsx).
Item {
    id: page
    property string accountId
    property string tab: "ledger"
    readonly property var account: Store.account(accountId)
    signal accountDeleted()
    signal navigate(string page, string accountId)
    readonly property var accountIcons: ({ checking: "landmark", savings: "piggy-bank", credit: "credit-card", cash: "banknote", investment: "trending-up", other: "wallet" })

    onAccountIdChanged: tab = "ledger"

    EmptyState { anchors.centerIn: parent; visible: Store.loaded && !page.account; iconName: "circle-help"; title: "Account not found"; message: "It may have been deleted on another device." }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 24; anchors.topMargin: 20
        visible: !!page.account
        spacing: 16

        RowLayout {
            Layout.fillWidth: true; spacing: 24
            Rectangle {
                width: 44; height: 44; radius: Theme.radiusMd
                color: page.account ? Theme.alpha(page.account.color, 0.14) : "transparent"
                Icon { anchors.centerIn: parent; name: page.account ? page.accountIcons[page.account.kind] || "wallet" : "wallet"; size: 20; color: page.account ? page.account.color : Theme.blue }
            }
            Column {
                Layout.fillWidth: true; spacing: 2
                Row {
                    spacing: 6
                    Text { text: page.account ? page.account.name : ""; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXl; font.weight: Font.DemiBold }
                    IconButton { anchors.verticalCenter: parent.verticalCenter; iconName: "settings"; tip: "Account settings"; onClicked: accountDialog.openFor(page.account) }
                }
                Text { text: page.account ? page.account.kind.charAt(0).toUpperCase() + page.account.kind.slice(1) + " account" : ""
                       color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
            }
            Repeater {
                model: page.account ? [
                    { l: "CURRENT", v: Fmt.money(page.account.current_balance), c: page.account.current_balance < 0 ? Theme.red : Theme.foreground },
                    { l: "RECONCILED", v: Fmt.money(page.account.reconciled_balance), c: Theme.foregroundMuted },
                    { l: "OUTSTANDING", v: page.account.unreconciled_count + " items", c: Theme.foregroundMuted }] : []
                delegate: Column {
                    required property var modelData
                    Text { anchors.right: parent.right; text: modelData.l; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: 10; font.letterSpacing: 0.6 }
                    Text { anchors.right: parent.right; text: modelData.v; color: modelData.c; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXl; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
                }
            }
            AppButton { text: "Add entry"; iconName: "plus"; variant: "filled"; tone: "blue"; onClicked: txDialog.openFor(null) }
        }

        // tabs
        Item {
            Layout.fillWidth: true; height: 40
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
            Row {
                height: parent.height; spacing: 4
                Repeater {
                    model: [{ id: "ledger", l: "Ledger", i: "book-open" }, { id: "insights", l: "Insights", i: "chart-column" }, { id: "notes", l: "Register notes", i: "notebook-pen" }]
                    delegate: Item {
                        required property var modelData
                        readonly property bool on: page.tab === modelData.id
                        width: tr.implicitWidth + 24; height: 40
                        Row {
                            id: tr; anchors.centerIn: parent; spacing: 8
                            Icon { name: modelData.i; size: 15; color: parent.parent.on ? Theme.foreground : Theme.foregroundMuted; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: modelData.l; color: parent.parent.on || tm.containsMouse ? Theme.foreground : Theme.foregroundMuted
                                   font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.Medium }
                        }
                        Rectangle { visible: parent.on; anchors.bottom: parent.bottom; x: 8; width: parent.width - 16; height: 2; radius: 1; color: Theme.blue }
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.tab = modelData.id }
                    }
                }
            }
        }

        Paper {
            visible: page.tab === "ledger"
            Layout.fillWidth: true; Layout.fillHeight: true
            LedgerView {
                anchors.fill: parent; anchors.topMargin: 12
                accountId: page.accountId
                onAddRequested: txDialog.openFor(null)
                onEditRequested: (e) => txDialog.openFor(e)
                onDeleteRequested: (e) => { confirmDelete.entry = e; confirmDelete.error = ""; confirmDelete.open() }
            }
        }

        ScrollView {
            visible: page.tab === "insights"
            Layout.fillWidth: true; Layout.fillHeight: true
            contentWidth: availableWidth; clip: true
            GridLayout {
                width: parent.width; columns: 2; columnSpacing: 16; rowSpacing: 16
                Loader { active: page.tab === "insights"; Layout.fillWidth: true; Layout.preferredHeight: 340
                         sourceComponent: BalanceCard { accountIds: [page.accountId] } }
                Loader { active: page.tab === "insights"; Layout.fillWidth: true; Layout.preferredHeight: 340
                         sourceComponent: CashflowCard { accountIds: [page.accountId] } }
                Loader { active: page.tab === "insights"; Layout.fillWidth: true; Layout.preferredHeight: 340
                         sourceComponent: CategoryCard { accountIds: [page.accountId] } }
                Loader { active: page.tab === "insights"; Layout.fillWidth: true; Layout.preferredHeight: 340
                         sourceComponent: BudgetCard { accountId: page.accountId; onManageRequested: page.navigate("budgets", "") } }
            }
        }

        NotesView {
            visible: page.tab === "notes"
            Layout.fillWidth: true; Layout.fillHeight: true
            account: page.account
        }
    }

    TransactionDialog { id: txDialog; accountId: page.accountId }
    AccountDialog { id: accountDialog; onDeleted: page.accountDeleted() }
    ConfirmDialog {
        id: confirmDelete
        property var entry: null
        title: "Delete this entry?"; danger: true; confirmText: "Delete"
        message: entry ? Fmt.date(entry.occurred_on) + " · <b>" + entry.payee + "</b> · " + Fmt.money(entry.amount) : ""
        onConfirmed: { busy = true; Supabase.remove("transactions", "id=eq." + entry.id, (err) => { busy = false; if (err) error = err; else close() }) }
    }
}
