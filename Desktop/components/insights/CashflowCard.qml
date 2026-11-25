import QtQuick
import QtQuick.Layouts
import MainApp

// Income vs spending (Web: insights/CashflowCard.tsx).
Card {
    id: card
    property var accountIds: null
    property string view: "month"
    property real totalIn: 0
    property real totalOut: 0

    title: "Income vs spending"
    iconName: "chart-column"
    implicitHeight: 340

    function load() {
        if (!Supabase.signedIn) return
        const t = Fmt.today()
        let from, bucket
        if (view === "week") { from = Fmt.addDays(t, -7 * 11); bucket = "week" }
        else if (view === "month") { from = Fmt.addMonths(Fmt.monthStart(t), -11); bucket = "month" }
        else { from = (+t.slice(0, 4) - 5) + "-01-01"; bucket = "year" }
        const args = { p_from: from, p_to: t, p_bucket: bucket }
        if (accountIds) args.p_account_ids = accountIds
        Supabase.rpc("report_cashflow", args, (err, rows) => {
            if (err) return
            const lab = view === "week" ? Fmt.dayShort : view === "month" ? Fmt.monthShort : (d => d.slice(0, 4))
            const tit = view === "week" ? (d => "Week of " + Fmt.dayShort(d)) : view === "month" ? Fmt.monthLong : (d => d.slice(0, 4))
            chart.labels = rows.map(r => lab(r.bucket))
            chart.titles = rows.map(r => tit(r.bucket))
            chart.inflow = rows.map(r => r.inflow)
            chart.outflow = rows.map(r => r.outflow)
            card.totalIn = rows.reduce((s, r) => s + r.inflow, 0)
            card.totalOut = rows.reduce((s, r) => s + r.outflow, 0)
        })
    }
    onViewChanged: load()
    onAccountIdsChanged: load()
    Component.onCompleted: load()
    Connections { target: Store; function onRevisionChanged() { card.load() } }

    actions: [
        Segmented { value: card.view; options: [{ value: "week", label: "Weekly" }, { value: "month", label: "Monthly" }, { value: "year", label: "Yearly" }]; onActivated: (v) => card.view = v }
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        RowLayout {
            spacing: 20
            Repeater {
                model: [{ l: "In", v: card.totalIn, c: Theme.foreground }, { l: "Out", v: card.totalOut, c: Theme.foreground },
                        { l: "Net", v: card.totalIn - card.totalOut, c: card.totalIn - card.totalOut >= 0 ? Theme.green : Theme.red }]
                delegate: Column {
                    required property var modelData
                    Text { text: modelData.l; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                    Text { text: Fmt.money(modelData.v); color: modelData.c; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textMd; font.weight: Font.Medium; font.features: ({ "tnum": 1 }) }
                }
            }
            Item { Layout.fillWidth: true }
            Legend { items: [{ label: "Income", color: Theme.chartInflow }, { label: "Spending", color: Theme.chartOutflow }] }
        }
        CashflowChart { id: chart; Layout.fillWidth: true; Layout.fillHeight: true }
    }
}
