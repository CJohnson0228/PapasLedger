import QtQuick
import QtQuick.Layouts
import MainApp

// Balance over time (Web: insights/BalanceCard.tsx). accountIds null = all
// accounts (net worth); "By account" draws one line per account in palette
// order, folding past 8 into "Other".
Card {
    id: card
    property var accountIds: null
    property string range: "1y"
    property string mode: "total"
    readonly property bool multi: !accountIds || accountIds.length > 1
    property var rows: []
    property real latest: 0
    property real change: 0

    title: multi ? "Net worth" : "Balance over time"
    iconName: "trending-up"
    implicitHeight: 340

    function scoped() { return Store.accounts.filter(a => !card.accountIds || card.accountIds.indexOf(a.id) >= 0) }
    function resolve() {
        const to = Fmt.today(), m0 = Fmt.monthStart(to)
        if (range === "3m") return { from: Fmt.addMonths(m0, -2), to: to, bucket: "week" }
        if (range === "6m") return { from: Fmt.addMonths(m0, -5), to: to, bucket: "month" }
        if (range === "1y") return { from: Fmt.addMonths(m0, -11), to: to, bucket: "month" }
        const first = scoped().map(a => a.opening_date).sort()[0] || Fmt.addMonths(to, -11)
        const from = Fmt.monthStart(first)
        const months = (+to.slice(0, 4) - +from.slice(0, 4)) * 12 + (+to.slice(5, 7) - +from.slice(5, 7))
        return { from: from, to: to, bucket: months > 48 ? "year" : "month" }
    }
    function load() {
        if (!Supabase.signedIn) return
        const r = resolve()
        const args = { p_from: r.from, p_to: r.to, p_bucket: r.bucket }
        if (accountIds) args.p_account_ids = accountIds
        Supabase.rpc("report_balance_history", args, (err, data) => { if (!err) { card.rows = data; build(r.bucket) } })
    }
    function build(bucket) {
        const buckets = [...new Set(rows.map(r => r.bucket))].sort()
        const fmt = bucket === "week" ? Fmt.dayShort : bucket === "year" ? (d => d.slice(0, 4)) : buckets.length > 12 ? Fmt.monthShortYear : Fmt.monthShort
        const tfmt = bucket === "month" ? Fmt.monthLong : bucket === "year" ? (d => d.slice(0, 4)) : (d => "Week of " + Fmt.dayShort(d))
        const by = {}
        for (const r of rows) by[r.bucket + "|" + r.account_id] = r.balance
        const accts = scoped()
        const total = buckets.map(b => {
            const vals = accts.map(a => by[b + "|" + a.id]).filter(v => v !== null && v !== undefined)
            return vals.length ? vals.reduce((s, v) => s + v, 0) : null
        })
        let series
        if (multi && mode === "accounts") {
            const shown = accts.length > 8 ? accts.slice(0, 7) : accts
            series = shown.map((a, i) => ({ id: a.id, label: a.name, color: Theme.chartPalette[i],
                values: buckets.map(b => { const v = by[b + "|" + a.id]; return v === undefined ? null : v }) }))
            if (accts.length > 8) {
                const rest = accts.slice(7)
                series.push({ id: "other", label: "Other (" + rest.length + ")", color: Theme.chartOther,
                    values: buckets.map(b => rest.reduce((s, a) => { const v = by[b + "|" + a.id]; return v === null || v === undefined ? s : (s || 0) + v }, null)) })
            }
        } else {
            series = [{ id: "total", label: multi ? "Net worth" : "Balance", color: Theme.chartBalance, values: total }]
        }
        const nn = total.filter(v => v !== null)
        latest = nn.length ? nn[nn.length - 1] : 0
        change = latest - (nn.length ? nn[0] : 0)
        chart.labels = buckets.map(fmt)
        chart.titles = buckets.map(tfmt)
        chart.area = series.length === 1
        chart.series = series
        legend.items = series.length > 1 ? series.map(s => ({ label: s.label, color: s.color })) : []
    }

    onRangeChanged: load()
    onModeChanged: load()
    onAccountIdsChanged: load()
    Component.onCompleted: load()
    Connections { target: Store; function onRevisionChanged() { card.load() } }

    actions: [
        Segmented { visible: card.multi; value: card.mode; options: [{ value: "total", label: "Total" }, { value: "accounts", label: "By account" }]; onActivated: (v) => card.mode = v },
        Segmented { value: card.range; options: [{ value: "3m", label: "3M" }, { value: "6m", label: "6M" }, { value: "1y", label: "1Y" }, { value: "all", label: "All" }]; onActivated: (v) => card.range = v }
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        RowLayout {
            spacing: 10
            Text { text: Fmt.money(card.latest); color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: 24; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
            Text { text: (card.change >= 0 ? "▲ " : "▼ ") + Fmt.money(Math.abs(card.change)); color: card.change >= 0 ? Theme.green : Theme.red
                   font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; font.features: ({ "tnum": 1 }) }
            Text { text: "over this range"; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
        }
        LineChart { id: chart; Layout.fillWidth: true; Layout.fillHeight: true }
        Legend { id: legend; Layout.fillWidth: true; visible: items.length > 0 }
    }
}
