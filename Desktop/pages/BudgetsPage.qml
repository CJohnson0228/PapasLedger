import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Monthly category budgets (Web: routes/app/Budgets.tsx). Scope "" = household.
ScrollView {
    id: page
    contentWidth: availableWidth
    clip: true
    property string scope: ""
    property var rows: []
    property var totals: []
    readonly property real budgeted: rows.reduce((s, r) => s + r.budgeted, 0)
    readonly property real spent: rows.reduce((s, r) => s + r.spent, 0)
    readonly property real capped: rows.reduce((s, r) => s + Math.min(r.spent, r.budgeted), 0)
    readonly property var unbudgeted: totals.filter(t => t.spent > 0 && t.category_id && t.kind !== "income" && !rows.some(r => r.category_id === t.category_id))

    function load() {
        const a = { p_month: stepper.month }
        if (scope) a.p_account_id = scope
        Supabase.rpc("report_budget_status", a, (e, d) => { if (!e) page.rows = d })
        const t = { p_from: stepper.month, p_to: Fmt.monthEnd(stepper.month) }
        if (scope) t.p_account_ids = [scope]
        Supabase.rpc("report_category_totals", t, (e, d) => { if (!e) page.totals = d })
    }
    onScopeChanged: load()
    Component.onCompleted: load()
    Connections { target: Store; function onRevisionChanged() { page.load() } }

    ColumnLayout {
        width: page.availableWidth - 48; x: 24; y: 20
        spacing: 16

        RowLayout {
            Layout.fillWidth: true; spacing: 12
            AppComboBox {
                Layout.preferredWidth: 260
                model: [{ value: "", text: "All accounts (household)" }].concat(Store.accounts.map(a => ({ value: a.id, text: a.name + " only" })))
                onActivated: page.scope = currentValue
            }
            MonthStepper { id: stepper; onMonthChanged: page.load() }
            Item { Layout.fillWidth: true }
            AppButton { text: "Add budget"; iconName: "plus"; variant: "filled"; tone: "blue"; onClicked: budgetDialog.openFor(null, "") }
        }

        RowLayout {
            Layout.fillWidth: true; spacing: 16
            Card {
                Layout.preferredWidth: 280; Layout.alignment: Qt.AlignTop; Layout.preferredHeight: 330
                title: "This month"; iconName: "target"
                ColumnLayout {
                    anchors.fill: parent; spacing: 6
                    Gauge { Layout.alignment: Qt.AlignHCenter; size: 190; value: page.budgeted ? (page.budgeted - page.capped) / page.budgeted * 100 : 0; sublabel: "left to spend" }
                    Repeater {
                        model: [{ l: "Budgeted", v: page.budgeted, c: Theme.foreground }, { l: "Spent", v: page.spent, c: Theme.foreground },
                                { l: "Remaining", v: page.budgeted - page.spent, c: page.budgeted - page.spent < 0 ? Theme.red : Theme.green }]
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Text { text: modelData.l; color: Theme.foregroundMuted; Layout.fillWidth: true; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                            MoneyText { value: modelData.v; color: modelData.c }
                        }
                    }
                }
            }
            Card {
                Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                Layout.preferredHeight: Math.max(330, page.rows.length * 64 + 70)
                title: page.scope ? "Budgets for " + (Store.account(page.scope) || { name: "" }).name : "Household budgets"
                iconName: "list-filter"; flushBody: true
                EmptyState { anchors.centerIn: parent; visible: page.rows.length === 0; iconName: "target"; title: "No budgets here yet"
                             message: page.scope ? "Set a monthly limit for a category on this account." : "Set a monthly limit for a category, counted across all accounts." }
                Column {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    Repeater {
                        model: page.rows
                        delegate: Rectangle {
                            id: budgetRow
                            required property var modelData
                            readonly property bool over: modelData.spent > modelData.budgeted
                            width: parent.width; height: 64; radius: Theme.radiusSm
                            color: bh.hovered ? Theme.alpha(Theme.elevated, 0.6) : "transparent"
                            HoverHandler { id: bh }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 12
                                Rectangle { width: 32; height: 32; radius: Theme.radiusSm; color: Theme.alpha(modelData.color, 0.14)
                                            Icon { anchors.centerIn: parent; name: modelData.icon; size: 15; color: modelData.color } }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 6
                                    RowLayout {
                                        Text { text: modelData.name; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.Medium }
                                        Text { visible: budgetRow.over; text: "Over by " + Fmt.money(modelData.spent - modelData.budgeted); color: Theme.red; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                                        Text { visible: !budgetRow.over && (modelData.pct || 0) >= 85; text: "Almost there"; color: Theme.orange; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                                        Item { Layout.fillWidth: true }
                                        MoneyText { value: modelData.spent; color: budgetRow.over ? Theme.red : Theme.foreground }
                                        Text { text: "of " + Fmt.money(modelData.budgeted); color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                                        IconButton { iconName: "pencil"; iconSize: 13; opacity: bh.hovered ? 1 : 0; tip: "Edit budget"; onClicked: budgetDialog.openFor(modelData, "") }
                                    }
                                    BudgetBar { Layout.fillWidth: true; pct: modelData.pct || 0; barColor: modelData.color }
                                }
                            }
                        }
                    }
                }
            }
        }

        Card {
            visible: page.unbudgeted.length > 0
            Layout.fillWidth: true; Layout.preferredHeight: 60 + Math.ceil(page.unbudgeted.length / 3) * 44
            title: "Spending without a budget"; iconName: "info"; flushBody: true
            GridLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                columns: 3; columnSpacing: 12; rowSpacing: 0
                Repeater {
                    model: page.unbudgeted
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredHeight: 44; spacing: 10
                        Icon { name: modelData.icon; size: 15; color: modelData.color }
                        Text { text: modelData.name; color: Theme.foreground; Layout.fillWidth: true; elide: Text.ElideRight; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                        MoneyText { value: modelData.spent; color: Theme.foregroundMuted; font.pixelSize: Theme.textSm }
                        AppButton { size: "sm"; text: "Budget it"; onClicked: budgetDialog.openFor(null, modelData.category_id) }
                    }
                }
            }
        }
        Item { height: 8 }
    }

    Modal {
        id: budgetDialog
        property var budget: null
        property string error: ""
        property bool busy: false
        dialogWidth: 420
        title: budget ? "Edit " + budget.name + " budget" : "Add monthly budget"

        function openFor(b, presetCategory) {
            budget = b; error = ""; busy = false
            catBox.model = [{ value: "", text: "Choose…" }].concat(Store.categories
                .filter(c => !c.archived && c.kind === "expense" && (b && c.id === b.category_id || !page.rows.some(r => r.category_id === c.id)))
                .map(c => ({ value: c.id, text: c.name })))
            catBox.selectValue(b ? b.category_id : presetCategory || "")
            amount.text = b ? String(b.budgeted) : ""
            open(); amount.forceActiveFocus()
        }
        function submit() {
            if (!catBox.currentValue) return error = "Pick a category."
            if (amount.text === "") return error = "Enter a monthly amount."
            busy = true
            const done = (err) => { busy = false; if (err) error = err; else close() }
            if (budget) Supabase.update("budgets", "id=eq." + budget.budget_id, { amount: amount.amount }, done)
            else Supabase.insert("budgets", { category_id: catBox.currentValue, account_id: page.scope || null, amount: amount.amount }, done)
        }

        FormField { label: "Category"; Layout.fillWidth: true; AppComboBox { id: catBox; enabled: !budgetDialog.budget } }
        FormField { label: "Monthly limit"; hint: page.scope ? "Counts spending in this account only." : "Counts spending across all accounts."
                    Layout.fillWidth: true; MoneyField { id: amount; Keys.onReturnPressed: budgetDialog.submit() } }
        Text { visible: budgetDialog.error !== ""; text: budgetDialog.error; color: Theme.red; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
        footerItems: [
            AppButton { visible: !!budgetDialog.budget; text: "Remove"; iconName: "trash-2"; tone: "red"
                        onClicked: Supabase.remove("budgets", "id=eq." + budgetDialog.budget.budget_id, (err) => { if (err) budgetDialog.error = err; else budgetDialog.close() }) },
            Item { Layout.fillWidth: true },
            AppButton { text: "Cancel"; onClicked: budgetDialog.close() },
            AppButton { text: "Save"; variant: "filled"; tone: "blue"; loading: budgetDialog.busy; onClicked: budgetDialog.submit() }
        ]
    }
}
