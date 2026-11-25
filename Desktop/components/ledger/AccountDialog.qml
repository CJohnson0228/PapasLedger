import QtQuick
import QtQuick.Layouts
import MainApp

// Create / edit / delete an account (Web: ledger/AccountModal.tsx).
Modal {
    id: dlg
    property var account: null
    property string kind: "checking"
    property string color: Theme.chartPalette[0]
    property string error: ""
    property bool busy: false
    signal created(string id)
    signal deleted()

    readonly property var kinds: [
        { value: "checking", text: "Checking" }, { value: "savings", text: "Savings" }, { value: "credit", text: "Credit card" },
        { value: "cash", text: "Cash" }, { value: "investment", text: "Investment" }, { value: "other", text: "Other" }]

    title: account ? "Account settings" : "New account"

    function openDatePicker() { openDate.openPicker() }   // screenshot tour

    function openFor(a) {
        account = a || null
        error = ""; busy = false
        nameField.text = account ? account.name : ""
        kindBox.selectValue(account ? account.kind : "checking")
        color = account ? account.color : Theme.chartPalette[0]
        openingField.text = account ? String(account.opening_balance) : ""
        openDate.value = account ? account.opening_date : Fmt.today()
        openDate.text = Fmt.date(openDate.value)
        open()
        nameField.forceActiveFocus()
    }

    function submit() {
        if (!nameField.text.trim()) return error = "Give the account a name."
        busy = true
        const row = { name: nameField.text.trim(), kind: kindBox.currentValue, color: color,
                      opening_balance: Number(openingField.text || 0), opening_date: openDate.value }
        if (account) Supabase.update("accounts", "id=eq." + account.id, row, (err) => { busy = false; if (err) error = err; else close() })
        else Supabase.insert("accounts", row, (err, rows) => { busy = false; if (err) error = err; else { close(); dlg.created(rows[0].id) } })
    }

    FormField { label: "Name"; Layout.fillWidth: true; AppTextField { id: nameField; maximumLength: 60; placeholderText: "e.g. Checking"; Keys.onReturnPressed: dlg.submit() } }
    RowLayout {
        Layout.fillWidth: true; spacing: 14
        FormField { label: "Type"; Layout.fillWidth: true; AppComboBox { id: kindBox; model: dlg.kinds } }
        FormField {
            label: "Color"; Layout.fillWidth: true
            Row {
                height: 40; spacing: 6
                Repeater {
                    model: Theme.chartPalette
                    delegate: Rectangle {
                        required property string modelData
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22; height: 22; radius: 11; color: modelData
                        border.width: dlg.color === modelData ? 2 : 0; border.color: Theme.foreground
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dlg.color = modelData }
                    }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true; spacing: 14
        FormField { label: "Opening balance"; hint: "Negative for a credit card or loan balance."; Layout.fillWidth: true
                    MoneyField { id: openingField; allowNegative: true } }
        FormField { label: "Opening date"; Layout.fillWidth: true; Layout.alignment: Qt.AlignTop; DateField { id: openDate } }
    }
    Text { visible: dlg.error !== ""; text: dlg.error; color: Theme.red; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; Layout.fillWidth: true; wrapMode: Text.WordWrap }

    footerItems: [
        AppButton { visible: !!dlg.account; text: "Delete account"; iconName: "trash-2"; tone: "red"; onClicked: confirmDelete.open() },
        Item { Layout.fillWidth: true },
        AppButton { text: "Cancel"; onClicked: dlg.close() },
        AppButton { text: dlg.account ? "Save" : "Create account"; variant: "filled"; tone: "blue"; loading: dlg.busy; onClicked: dlg.submit() }
    ]

    ConfirmDialog {
        id: confirmDelete
        title: "Delete this account?"
        danger: true
        confirmText: "Delete forever"
        message: dlg.account ? "This permanently deletes <b>" + dlg.account.name + "</b>, all " + dlg.account.transaction_count +
                 " of its entries, its register notes and budgets. This can’t be undone." : ""
        onConfirmed: {
            busy = true
            Supabase.remove("accounts", "id=eq." + dlg.account.id, (err) => {
                busy = false
                if (err) { error = err; return }
                confirmDelete.close(); dlg.close(); dlg.deleted()
            })
        }
    }
}
