import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Add / edit a ledger entry (Web: ledger/TransactionModal.tsx).
Modal {
    id: dlg
    property string accountId
    property var entry: null
    property string direction: "payment"
    property string error: ""
    property bool busy: false
    property bool touchedCategory: false
    property var suggestions: []

    title: entry ? "Edit entry" : "Add entry"

    function openFor(e) {
        entry = e || null
        error = ""; busy = false; suggestions = []
        touchedCategory = !!entry
        direction = entry && entry.amount > 0 ? "deposit" : "payment"
        dateField.value = entry ? entry.occurred_on : Fmt.today()
        dateField.text = Fmt.date(dateField.value)
        amountField.text = entry ? Math.abs(entry.amount).toFixed(2) : ""
        payeeField.text = entry ? entry.payee : ""
        checkField.text = entry && entry.check_num ? entry.check_num : ""
        memoField.text = entry && entry.memo ? entry.memo : ""
        categoryBox.selectValue(entry && entry.category_id ? entry.category_id : "")
        open()
        if (!entry) amountField.forceActiveFocus()
    }

    function submit() {
        const n = Number(amountField.text)
        if (!amountField.text || !(n > 0)) return error = "Enter an amount greater than zero."
        if (!dateField.valid) return error = "Enter a date like 11/24/2026."
        if (!payeeField.text.trim()) return error = "Who was it paid to (or from)?"
        busy = true
        const row = {
            account_id: accountId,
            occurred_on: Fmt.parseUserDate(dateField.text),
            payee: payeeField.text.trim(),
            category_id: categoryBox.currentValue || null,
            check_num: direction === "payment" && checkField.text.trim() ? checkField.text.trim() : null,
            amount: direction === "deposit" ? n : -n,
            memo: memoField.text.trim() || null,
        }
        const done = (err) => { busy = false; if (err) error = err; else close() }
        if (entry) Supabase.update("transactions", "id=eq." + entry.id, row, done)
        else Supabase.insert("transactions", row, done)
    }

    function pick(s) {
        payeeField.text = s.payee
        suggestions = []
        if (!touchedCategory) categoryBox.selectValue(s.category_id || "")
        if (!amountField.text) { amountField.text = Math.abs(s.amount).toFixed(2); direction = s.amount > 0 ? "deposit" : "payment" }
    }

    Timer {
        id: suggestTimer; interval: 150
        onTriggered: {
            const q = payeeField.text.trim()
            if (!q || !payeeField.activeFocus) { dlg.suggestions = []; return }
            Supabase.rpc("payee_suggestions", { p_query: q, p_limit: 8 }, (err, rows) => {
                if (!err) dlg.suggestions = rows.filter(r => r.payee !== payeeField.text)
            })
        }
    }

    // Deposit / Payment toggle
    Rectangle {
        Layout.fillWidth: true; height: 44; radius: Theme.radiusMd
        color: Theme.elevated; border.color: Theme.border
        RowLayout {
            anchors.fill: parent; anchors.margins: 4; spacing: 4
            Repeater {
                model: [{ v: "payment", l: "Payment", i: "arrow-up-right", c: Theme.red }, { v: "deposit", l: "Deposit", i: "arrow-down-right", c: Theme.green }]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool on: dlg.direction === modelData.v
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: Theme.radiusSm
                    color: on ? Theme.alpha(modelData.c, 0.15) : "transparent"
                    border.color: on ? Theme.alpha(modelData.c, 0.4) : "transparent"
                    Row {
                        anchors.centerIn: parent; spacing: 8
                        Icon { name: modelData.i; size: 15; color: parent.parent.on ? modelData.c : Theme.foregroundMuted; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.l; color: parent.parent.on ? modelData.c : Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.Medium }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dlg.direction = modelData.v }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true; spacing: 14
        FormField { label: "Date"; Layout.fillWidth: true; DateField { id: dateField } }
        FormField { label: "Amount"; Layout.fillWidth: true; MoneyField { id: amountField; Keys.onReturnPressed: dlg.submit() } }
    }

    FormField {
        label: dlg.direction === "deposit" ? "Received from" : "Paid to"
        Layout.fillWidth: true
        z: 5
        AppTextField {
            id: payeeField
            placeholderText: dlg.direction === "deposit" ? "e.g. Social Security" : "e.g. Kroger"
            maximumLength: 120
            onTextEdited: suggestTimer.restart()
            onActiveFocusChanged: if (!activeFocus) Qt.callLater(() => dlg.suggestions = [])
            Keys.onReturnPressed: dlg.submit()
            Rectangle {
                visible: dlg.suggestions.length > 0
                y: parent.height + 4; width: parent.width; z: 20
                height: sugCol.implicitHeight + 8
                radius: Theme.radiusSm; color: Theme.elevated; border.color: Theme.borderStrong
                Column {
                    id: sugCol; x: 4; y: 4; width: parent.width - 8
                    Repeater {
                        model: dlg.suggestions
                        delegate: Rectangle {
                            required property var modelData
                            width: sugCol.width; height: 32; radius: 4
                            color: sm.containsMouse ? Theme.active : "transparent"
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                Text { text: modelData.payee; color: Theme.foreground; Layout.fillWidth: true; elide: Text.ElideRight; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                                Text { text: { const c = Store.category(modelData.category_id); return c ? c.name : "" }
                                       color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                                Text { text: Fmt.money(modelData.amount); color: modelData.amount > 0 ? Theme.green : Theme.foregroundMuted
                                       font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; font.features: ({ "tnum": 1 }) }
                            }
                            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onPressed: dlg.pick(modelData) }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true; spacing: 14
        FormField {
            label: "Category"; Layout.fillWidth: true
            AppComboBox {
                id: categoryBox
                model: [{ value: "", text: "Uncategorized" }].concat(
                    Store.categories.filter(c => !c.archived || (dlg.entry && c.id === dlg.entry.category_id)).map(c => ({ value: c.id, text: c.name })))
                onActivated: dlg.touchedCategory = true
            }
        }
        FormField { label: "Check #"; Layout.fillWidth: true; AppTextField { id: checkField; enabled: dlg.direction === "payment"; maximumLength: 20 } }
    }

    FormField {
        label: "Memo (optional)"; Layout.fillWidth: true
        AppTextField { id: memoField; maximumLength: 500 }
    }

    Text { visible: dlg.error !== ""; text: dlg.error; color: Theme.red; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; wrapMode: Text.WordWrap; Layout.fillWidth: true }

    footerItems: [
        Item { Layout.fillWidth: true },
        AppButton { text: "Cancel"; onClicked: dlg.close() },
        AppButton {
            text: dlg.entry ? "Save changes" : dlg.direction === "deposit" ? "Add deposit" : "Add payment"
            variant: "filled"; tone: dlg.direction === "deposit" ? "green" : "blue"
            loading: dlg.busy; onClicked: dlg.submit()
        }
    ]
}
