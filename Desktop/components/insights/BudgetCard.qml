import QtQuick
import QtQuick.Layouts
import MainApp

// Budget vs actual for one month (Web: insights/BudgetCard.tsx).
// accountId "" = household (user-wide) budgets.
Card {
    id: card
    property string accountId: ""
    property bool compact: false
    property var rows: []
    readonly property real budgeted: rows.reduce((s, r) => s + r.budgeted, 0)
    readonly property real capped: rows.reduce((s, r) => s + Math.min(r.spent, r.budgeted), 0)
    readonly property int overCount: rows.filter(r => r.spent > r.budgeted).length
    readonly property real leftPct: budgeted > 0 ? (budgeted - capped) / budgeted * 100 : 0
    signal manageRequested()

    title: compact ? "Budget" : "Budget vs actual"
    iconName: "target"
    implicitHeight: 340

    function load() {
        if (!Supabase.signedIn) return
        const args = { p_month: stepper.month }
        if (accountId) args.p_account_id = accountId
        Supabase.rpc("report_budget_status", args, (err, data) => { if (!err) card.rows = data })
    }
    onAccountIdChanged: load()
    Component.onCompleted: load()
    Connections { target: Store; function onRevisionChanged() { card.load() } }

    actions: [ MonthStepper { id: stepper; onMonthChanged: card.load() } ]

    ColumnLayout {
        anchors.centerIn: parent
        visible: card.rows.length === 0
        EmptyState { iconName: "target"; title: "No budgets yet"; message: "Set monthly limits by category to track spending." }
        AppButton { Layout.alignment: Qt.AlignHCenter; text: "Set up budgets"; tone: "blue"; onClicked: card.manageRequested() }
    }

    RowLayout {
        anchors.fill: parent
        visible: card.rows.length > 0
        spacing: 20
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter | (card.compact ? Qt.AlignHCenter : 0)
            Layout.fillWidth: card.compact
            spacing: 2
            Gauge { Layout.alignment: Qt.AlignHCenter; value: card.leftPct; sublabel: "of budget left" }
            Text { Layout.alignment: Qt.AlignHCenter; text: Fmt.money(card.budgeted - card.capped) + " left of " + Fmt.money(card.budgeted)
                   color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; font.features: ({ "tnum": 1 }) }
            Row {
                Layout.alignment: Qt.AlignHCenter; visible: card.overCount > 0; spacing: 4
                Icon { name: "circle-alert"; size: 12; color: Theme.red; anchors.verticalCenter: parent.verticalCenter }
                Text { text: card.overCount + " over budget"; color: Theme.red; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
            }
        }
        ListView {
            visible: !card.compact
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 12
            model: card.rows
            delegate: ColumnLayout {
                required property var modelData
                width: ListView.view.width
                spacing: 5
                RowLayout {
                    spacing: 8
                    Icon { name: modelData.icon; size: 14; color: modelData.color }
                    Text { text: modelData.name; color: Theme.foreground; elide: Text.ElideRight; Layout.fillWidth: true; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                    Text { text: Fmt.money(modelData.spent); color: modelData.spent > modelData.budgeted ? Theme.red : Theme.foreground
                           font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1; font.features: ({ "tnum": 1 }) }
                    Text { text: "/ " + Fmt.money(modelData.budgeted); color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1; font.features: ({ "tnum": 1 }) }
                }
                BudgetBar { Layout.fillWidth: true; pct: modelData.pct || 0; barColor: modelData.color }
            }
        }
    }
}
