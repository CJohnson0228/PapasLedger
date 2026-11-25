import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// User-wide overview (Web: routes/app/Dashboard.tsx).
ScrollView {
    id: page
    signal navigate(string page, string accountId)
    signal addAccount()
    contentWidth: availableWidth
    clip: true

    property var cash: []
    property var budgets: []
    property var recent: []
    readonly property string thisMonth: Fmt.monthStart(Fmt.today())
    readonly property string lastMonth: Fmt.addMonths(thisMonth, -1)
    readonly property var now: cash.find(c => c.bucket === thisMonth) || ({ inflow: 0, outflow: 0 })
    readonly property var prev: cash.find(c => c.bucket === lastMonth) || ({ inflow: 0, outflow: 0 })
    readonly property real budgeted: budgets.reduce((s, b) => s + b.budgeted, 0)
    readonly property real spentInBudget: budgets.reduce((s, b) => s + b.spent, 0)

    function pctChange(a, b) { return b ? (a - b) / Math.abs(b) * 100 : NaN }
    function load() {
        Supabase.rpc("report_cashflow", { p_from: lastMonth, p_to: Fmt.today(), p_bucket: "month" }, (e, d) => { if (!e) page.cash = d })
        Supabase.rpc("report_budget_status", { p_month: thisMonth }, (e, d) => { if (!e) page.budgets = d })
        Supabase.select("ledger_entries", "select=*&is_opening_balance=eq.false&order=occurred_on.desc,created_at.desc&limit=7",
                        (e, d) => { if (!e) page.recent = d })
    }
    Component.onCompleted: load()
    Connections { target: Store; function onRevisionChanged() { page.load() } }

    // ---- empty state (first run)
    Item {
        visible: Store.loaded && Store.accounts.length === 0
        width: page.availableWidth; height: 480
        Paper {
            anchors.centerIn: parent; width: 480; height: 260
            ColumnLayout {
                anchors.centerIn: parent; spacing: 16
                EmptyState { iconName: "wallet"; title: "Welcome, " + Supabase.displayName + "!"
                             message: "Start by adding an account, or bring in everything from the old Papa’s Ledger app." }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter; spacing: 8
                    AppButton { text: "Add an account"; iconName: "plus"; variant: "filled"; tone: "blue"; onClicked: page.addAccount() }
                    AppButton { text: "Import a backup"; iconName: "upload"; variant: "outlined"; onClicked: page.navigate("import", "") }
                }
            }
        }
    }

    ColumnLayout {
        visible: Store.accounts.length > 0
        width: page.availableWidth - 48
        x: 24; y: 20
        spacing: 16

        Text { text: "Good to see you, <font color='" + Theme.foreground + "'>" + Supabase.displayName + "</font>. Here’s where everything stands."
               textFormat: Text.StyledText; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1 }

        GridLayout {
            Layout.fillWidth: true
            columns: page.availableWidth > 1100 ? 4 : 2
            columnSpacing: 16; rowSpacing: 16
            StatCard {
                Layout.fillWidth: true; label: "Total balance"; iconName: "wallet"; accent: Theme.blue
                value: Fmt.money(Store.totalBalance()); footnote: Store.activeAccounts().length + " accounts"
            }
            StatCard {
                readonly property real d: page.pctChange(page.now.inflow, page.prev.inflow)
                Layout.fillWidth: true; label: "Income"; iconName: "arrow-down-right"; accent: Theme.green
                value: Fmt.money(page.now.inflow)
                delta: isNaN(d) ? "" : Math.abs(d).toFixed(1) + "%"; deltaPositive: d >= 0
                footnote: Fmt.monthLong(page.thisMonth) + " · last month " + Fmt.money(page.prev.inflow)
            }
            StatCard {
                readonly property real d: page.pctChange(page.now.outflow, page.prev.outflow)
                Layout.fillWidth: true; label: "Spending"; iconName: "arrow-up-right"; accent: Theme.yellow
                value: Fmt.money(page.now.outflow)
                delta: isNaN(d) ? "" : Math.abs(d).toFixed(1) + "%"; deltaPositive: d <= 0
                footnote: Fmt.monthLong(page.thisMonth) + " · last month " + Fmt.money(page.prev.outflow)
            }
            StatCard {
                Layout.fillWidth: true; label: "Budget used"; iconName: "target"; accent: Theme.purple
                value: page.budgeted ? Math.round(page.spentInBudget / page.budgeted * 100) + "%" : "—"
                footnote: page.budgeted ? Fmt.money(page.spentInBudget) + " of " + Fmt.money(page.budgeted) : "No budgets set"
            }
        }

        RowLayout {
            Layout.fillWidth: true; spacing: 16
            BalanceCard { Layout.fillWidth: true; Layout.preferredWidth: 6; Layout.preferredHeight: 340; accountIds: null }
            CashflowCard { Layout.fillWidth: true; Layout.preferredWidth: 5; Layout.preferredHeight: 340; accountIds: null }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 16
            CategoryCard { Layout.fillWidth: true; Layout.preferredWidth: 5; Layout.preferredHeight: 340; accountIds: null }
            BudgetCard { Layout.fillWidth: true; Layout.preferredWidth: 4; Layout.preferredHeight: 340; accountId: ""; compact: true
                         onManageRequested: page.navigate("budgets", "") }
            Card {
                Layout.fillWidth: true; Layout.preferredWidth: 5; Layout.preferredHeight: 340
                title: "Recent activity"; iconName: "receipt"; flushBody: true
                ListView {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    clip: true; model: page.recent
                    delegate: Rectangle {
                        required property var modelData
                        width: ListView.view.width; height: 48; radius: Theme.radiusSm
                        color: rm.containsMouse ? Theme.elevated : "transparent"
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 12
                            Rectangle { width: 32; height: 32; radius: Theme.radiusSm; color: Theme.elevated
                                Icon { anchors.centerIn: parent; name: modelData.category_icon || "circle-help"; size: 15; color: modelData.category_color || Theme.foregroundMuted } }
                            Column {
                                Layout.fillWidth: true
                                Text { width: parent.width; text: modelData.payee; elide: Text.ElideRight; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1 }
                                Text { width: parent.width; elide: Text.ElideRight; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs
                                       text: { const a = Store.account(modelData.account_id); return (a ? a.name : "") + " · " + Fmt.date(modelData.occurred_on) } }
                            }
                            MoneyText { value: modelData.amount; colored: true; signed: true; font.weight: Font.Medium }
                        }
                        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.navigate("account", modelData.account_id) }
                    }
                }
            }
        }
        Item { height: 8 }
    }
}
