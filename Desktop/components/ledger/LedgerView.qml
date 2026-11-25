import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// The register (Web: ledger/LedgerTable.tsx): Year tabs, Month tabs (only
// months with entries, newest selected by default — like the legacy app),
// then the entries with running balance.
Item {
    id: view
    property string accountId
    property var months: []          // [{month, entry_count}] — months that have entries
    property string pickedYear: ""
    property string pickedMonth: ""
    property var rows: []
    signal addRequested()
    signal editRequested(var entry)
    signal deleteRequested(var entry)

    readonly property var years: [...new Set(months.map(m => m.month.slice(0, 4)))]
    readonly property bool pickedValid: pickedMonth !== "" && months.some(m => m.month === pickedMonth)
    readonly property string month: pickedValid ? pickedMonth : (months.length ? months[months.length - 1].month : "")
    readonly property string year: pickedValid && pickedYear ? pickedYear : month.slice(0, 4)
    readonly property var monthsInYear: months.filter(m => m.month.startsWith(year))

    // Column widths shared by header + rows
    readonly property var cols: ({ rec: 52, date: 96, chk: 64, cat: 170, debit: 110, credit: 110, bal: 130, act: 76 })
    readonly property real payeeW: Math.max(160, width - cols.rec - cols.date - cols.chk - cols.cat - cols.debit - cols.credit - cols.bal - cols.act - 24)

    function loadMonths() {
        if (!accountId) return
        Supabase.rpc("ledger_months", { p_account_id: accountId }, (err, data) => { if (!err) view.months = data })
    }
    function loadRows() {
        if (!accountId || !month) { rows = []; return }
        Supabase.select("ledger_entries",
            "select=*&account_id=eq." + accountId + "&occurred_on=gte." + Fmt.monthStart(month) +
            "&occurred_on=lte." + Fmt.monthEnd(month) + "&order=position",
            (err, data) => { if (!err) view.rows = data })
    }
    function toggleReconciled(entry) {
        // Optimistic, like the old checkbox.
        rows = rows.map(r => r.id === entry.id ? Object.assign({}, r, { reconciled: !r.reconciled }) : r)
        Supabase.update("transactions", "id=eq." + entry.id, { reconciled: !entry.reconciled }, (err) => { if (err) loadRows() })
    }
    function pickYear(y) {
        const inYear = months.filter(m => m.month.startsWith(y))
        pickedYear = y
        pickedMonth = inYear.length ? inYear[inYear.length - 1].month : ""
    }

    onAccountIdChanged: { pickedYear = ""; pickedMonth = ""; loadMonths() }
    onMonthChanged: loadRows()
    Component.onCompleted: loadMonths()
    Connections { target: Store; function onRevisionChanged() { view.loadMonths(); view.loadRows() } }

    EmptyState {
        anchors.centerIn: parent
        visible: view.months.length === 0
        iconName: "book-open"; title: "No entries yet"; message: "Click “Add entry” to record the first one."
    }

    ColumnLayout {
        anchors.fill: parent
        visible: view.months.length > 0
        spacing: 0

        // ---- year tabs
        Flow {
            Layout.fillWidth: true; Layout.leftMargin: 16; Layout.rightMargin: 16
            spacing: 4
            Repeater {
                model: view.years
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool on: modelData === view.year
                    width: yl.implicitWidth + 24; height: 28; radius: Theme.radiusSm
                    color: on ? Theme.active : ym.containsMouse ? Theme.elevated : "transparent"
                    border.color: on ? Theme.borderStrong : "transparent"
                    Text { id: yl; anchors.centerIn: parent; text: modelData; color: parent.on ? Theme.foreground : Theme.foregroundMuted
                           font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.Medium; font.features: ({ "tnum": 1 }) }
                    MouseArea { id: ym; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: view.pickYear(modelData) }
                }
            }
        }
        // ---- month tabs
        Flow {
            Layout.fillWidth: true; Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 6
            spacing: 2
            Repeater {
                model: view.monthsInYear
                delegate: Item {
                    required property var modelData
                    readonly property bool on: modelData.month === view.month
                    width: ml.implicitWidth + 20; height: 30
                    Text {
                        id: ml; anchors.centerIn: parent
                        text: Fmt.monthNames[+modelData.month.slice(5, 7) - 1]
                        color: parent.on ? Theme.blue : mm.containsMouse ? Theme.foreground : Theme.foregroundMuted
                        font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs + 1; font.weight: Font.Medium
                    }
                    Rectangle { visible: parent.on; height: 2; radius: 1; color: Theme.blue; anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 8; anchors.bottomMargin: 0 }
                    MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { view.pickedYear = view.year; view.pickedMonth = modelData.month } }
                }
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.topMargin: 10; height: 1; color: Theme.border }

        // ---- header
        Row {
            Layout.fillWidth: true; Layout.leftMargin: 12
            height: 36
            Repeater {
                model: [
                    { t: "Rec.", w: view.cols.rec, a: Text.AlignHCenter }, { t: "Date", w: view.cols.date, a: Text.AlignLeft },
                    { t: "Chk #", w: view.cols.chk, a: Text.AlignLeft }, { t: "Payee", w: view.payeeW, a: Text.AlignLeft },
                    { t: "Category", w: view.cols.cat, a: Text.AlignLeft }, { t: "Debit", w: view.cols.debit, a: Text.AlignRight },
                    { t: "Credit", w: view.cols.credit, a: Text.AlignRight }, { t: "Balance", w: view.cols.bal, a: Text.AlignRight }]
                delegate: Text {
                    required property var modelData
                    width: modelData.w; height: 36; leftPadding: 6; rightPadding: 6
                    text: modelData.t; horizontalAlignment: modelData.a; verticalAlignment: Text.AlignVCenter
                    color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; font.weight: Font.Medium
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

        // ---- rows
        ListView {
            id: list
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            model: view.rows
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                id: rowItem
                required property var modelData
                readonly property bool locked: modelData.reconciled || modelData.is_opening_balance
                width: list.width; height: modelData.memo ? 52 : 42
                color: hov.hovered ? Theme.alpha(Theme.elevated, 0.7) : "transparent"
                HoverHandler { id: hov }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.alpha(Theme.border, 0.6) }
                Row {
                    x: 12; height: parent.height
                    // reconcile checkbox
                    Item {
                        width: view.cols.rec; height: parent.height
                        Rectangle {
                            anchors.centerIn: parent; width: 20; height: 20; radius: 5
                            color: modelData.reconciled ? Theme.alpha(Theme.green, 0.9) : "transparent"
                            border.color: modelData.reconciled ? Theme.green : cbm.containsMouse && !modelData.is_opening_balance ? Theme.green : Theme.borderStrong
                            Icon { anchors.centerIn: parent; visible: modelData.reconciled; name: "check"; size: 14; color: Theme.background }
                            MouseArea {
                                id: cbm; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
                                enabled: !modelData.is_opening_balance
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: view.toggleReconciled(modelData)
                            }
                            ToolTip.visible: cbm.containsMouse; ToolTip.delay: 700
                            ToolTip.text: modelData.is_opening_balance ? "Opening balance" : modelData.reconciled ? "Reconciled — click to undo" : "Mark as reconciled"
                        }
                    }
                    Text { width: view.cols.date; height: parent.height; leftPadding: 6; verticalAlignment: Text.AlignVCenter
                           text: Fmt.date(modelData.occurred_on); color: modelData.reconciled ? Theme.foregroundMuted : Theme.foreground
                           font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.features: ({ "tnum": 1 }) }
                    Text { width: view.cols.chk; height: parent.height; leftPadding: 6; verticalAlignment: Text.AlignVCenter
                           text: modelData.check_num || ""; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                    Column {
                        width: view.payeeW; anchors.verticalCenter: parent.verticalCenter; leftPadding: 6
                        Text { width: parent.width - 12; text: modelData.payee; elide: Text.ElideRight
                               color: modelData.reconciled ? Theme.foregroundMuted : Theme.foreground
                               font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.italic: modelData.is_opening_balance }
                        Text { visible: !!modelData.memo; width: parent.width - 12; text: modelData.memo || ""; elide: Text.ElideRight
                               color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                    }
                    Item {
                        width: view.cols.cat; height: parent.height
                        CategoryBadge {
                            visible: !modelData.is_opening_balance
                            x: 6; anchors.verticalCenter: parent.verticalCenter
                            maxWidth: parent.width - 12
                            name: modelData.category_name || ""; iconName: modelData.category_icon || "tag"; tint: modelData.category_color || Theme.foregroundMuted
                        }
                    }
                    MoneyText { width: view.cols.debit; height: parent.height; rightPadding: 6; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                                visible: modelData.amount < 0; value: -modelData.amount; color: Theme.red }
                    Item { width: view.cols.debit; height: 1; visible: modelData.amount >= 0 }
                    MoneyText { width: view.cols.credit; height: parent.height; rightPadding: 6; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                                visible: modelData.amount > 0; value: modelData.amount; color: Theme.green }
                    Item { width: view.cols.credit; height: 1; visible: modelData.amount <= 0 }
                    MoneyText { width: view.cols.bal; height: parent.height; rightPadding: 6; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                                value: modelData.running_balance; color: modelData.running_balance < 0 ? Theme.red : Theme.foreground; font.weight: Font.Medium }
                    Row {
                        width: view.cols.act; height: parent.height; layoutDirection: Qt.RightToLeft; spacing: 2
                        visible: !rowItem.locked && hov.hovered
                        IconButton { anchors.verticalCenter: parent.verticalCenter; iconName: "trash-2"; iconSize: 14; hoverColor: Theme.red; hoverBackground: Theme.alpha(Theme.red, 0.12); tip: "Delete entry"
                                     onClicked: view.deleteRequested(modelData) }
                        IconButton { anchors.verticalCenter: parent.verticalCenter; iconName: "pencil"; iconSize: 14; tip: "Edit entry"; onClicked: view.editRequested(modelData) }
                    }
                }
            }
            footer: Item {
                width: list.width; height: view.rows.length ? 40 : 0
                visible: view.rows.length > 0
                readonly property real mIn: view.rows.filter(r => !r.is_opening_balance && r.amount > 0).reduce((s, r) => s + r.amount, 0)
                readonly property real mOut: view.rows.filter(r => r.amount < 0).reduce((s, r) => s - r.amount, 0)
                Row {
                    x: 12; height: parent.height
                    Text { width: view.cols.rec + view.cols.date + view.cols.chk + view.payeeW + view.cols.cat; height: parent.height; rightPadding: 6
                           horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                           text: view.month ? Fmt.monthNames[+view.month.slice(5, 7) - 1] + " totals" : ""
                           color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                    MoneyText { width: view.cols.debit; height: parent.height; rightPadding: 6; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                                value: parent.parent.mOut; color: Theme.red; font.pixelSize: Theme.textXs + 1 }
                    MoneyText { width: view.cols.credit; height: parent.height; rightPadding: 6; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                                value: parent.parent.mIn; color: Theme.green; font.pixelSize: Theme.textXs + 1 }
                    MoneyText { width: view.cols.bal; height: parent.height; rightPadding: 6; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                                value: view.rows.length ? view.rows[view.rows.length - 1].running_balance : 0; color: Theme.foregroundMuted; font.pixelSize: Theme.textXs + 1 }
                }
            }
        }
    }
}
