import QtQuick
import QtQuick.Layouts
import MainApp

// Spending by category for one month (Web: insights/CategoryCard.tsx).
// Top 7 + "Other" — palette never cycles.
Card {
    id: card
    property var accountIds: null
    property var slices: []
    property real total: 0

    title: "Spending by category"
    iconName: "chart-pie"
    implicitHeight: 340

    function load() {
        if (!Supabase.signedIn) return
        const args = { p_from: stepper.month, p_to: Fmt.monthEnd(stepper.month) }
        if (accountIds) args.p_account_ids = accountIds
        Supabase.rpc("report_category_totals", args, (err, rows) => {
            if (err) return
            const spent = rows.filter(r => r.spent > 0).sort((a, b) => b.spent - a.spent)
            const head = spent.length > 8 ? spent.slice(0, 7) : spent
            const tail = spent.slice(head.length)
            const s = head.map(r => ({ id: r.category_id || "none", label: r.name, value: r.spent, color: r.color, icon: r.icon }))
            if (tail.length) s.push({ id: "other", label: "Other (" + tail.length + ")", value: tail.reduce((a, r) => a + r.spent, 0), color: Theme.chartOther, icon: "ellipsis" })
            card.slices = s
            card.total = spent.reduce((a, r) => a + r.spent, 0)
        })
    }
    onAccountIdsChanged: load()
    Component.onCompleted: load()
    Connections { target: Store; function onRevisionChanged() { card.load() } }

    actions: [ MonthStepper { id: stepper; onMonthChanged: card.load() } ]

    EmptyState {
        anchors.centerIn: parent
        visible: card.slices.length === 0
        iconName: "chart-pie"; title: "No spending this month"
    }
    RowLayout {
        anchors.fill: parent
        visible: card.slices.length > 0
        spacing: 20
        DonutChart { id: donut; slices: card.slices; readonly property int d: card.width < 520 ? 140 : 180
                     Layout.preferredWidth: d; Layout.preferredHeight: d; thickness: d < 160 ? 18 : 22; Layout.alignment: Qt.AlignVCenter }
        ListView {
            id: legendList
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            model: card.slices
            spacing: 2
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; height: 28; radius: 4
                color: donut.activeId === modelData.id ? Theme.elevated : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 8
                    Rectangle { width: 10; height: 10; radius: 3; color: modelData.color }
                    Text { text: modelData.label; color: Theme.foregroundMuted; elide: Text.ElideRight; Layout.fillWidth: true; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                    Text { text: Fmt.money(modelData.value); color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; font.features: ({ "tnum": 1 }) }
                    Text { visible: legendList.width > 250; text: Math.round(modelData.value / card.total * 100) + "%"; color: Theme.foregroundSubtle; horizontalAlignment: Text.AlignRight
                           Layout.preferredWidth: 34; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: donut.activeId = modelData.id; onExited: donut.activeId = "" }
            }
        }
    }
}
