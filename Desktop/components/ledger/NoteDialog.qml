import QtQuick
import QtQuick.Layouts
import MainApp

// Add a register (reconciliation) note. Prefills like the legacy app:
// Checkbook = current balance, Outstanding = unreconciled total.
Modal {
    id: dlg
    property var account: null
    property string error: ""
    property bool busy: false
    readonly property real diff: cbField.amount + outField.amount - bankField.amount
    title: "Add register note"
    dialogWidth: 420

    function openFor(a) {
        account = a; error = ""; busy = false
        dateField.value = Fmt.today(); dateField.text = Fmt.date(dateField.value)
        cbField.text = Number(a.current_balance || 0).toFixed(2)
        outField.text = Number(a.outstanding_total || 0).toFixed(2)
        bankField.text = ""
        open(); bankField.forceActiveFocus()
    }
    function submit() {
        if (bankField.text === "") return error = "Enter the balance shown on your bank statement."
        busy = true
        Supabase.insert("reconciliation_notes", {
            account_id: account.id, noted_on: dateField.value,
            checkbook_balance: cbField.amount, outstanding_total: outField.amount, bank_balance: bankField.amount
        }, (err) => { busy = false; if (err) error = err; else close() })
    }

    FormField { label: "Date"; Layout.fillWidth: true; DateField { id: dateField } }
    FormField { label: "Checkbook balance"; Layout.fillWidth: true; MoneyField { id: cbField; allowNegative: true } }
    FormField { label: "Outstanding items"; hint: "Total of entries not yet reconciled."; Layout.fillWidth: true; MoneyField { id: outField; allowNegative: true } }
    FormField { label: "Bank balance"; Layout.fillWidth: true; MoneyField { id: bankField; allowNegative: true; Keys.onReturnPressed: dlg.submit() } }
    Rectangle {
        Layout.fillWidth: true; height: 42; radius: Theme.radiusSm; color: Theme.elevated
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
            Text { text: "Difference"; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; Layout.fillWidth: true }
            Text {
                text: bankField.text === "" ? "—" : Fmt.money(dlg.diff)
                color: bankField.text === "" ? Theme.foregroundSubtle : Math.abs(dlg.diff) < 0.005 ? Theme.foreground : dlg.diff > 0 ? Theme.green : Theme.red
                font.family: Theme.fontFamilySans; font.pixelSize: Theme.textMd; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
            }
        }
    }
    Text { visible: dlg.error !== ""; text: dlg.error; color: Theme.red; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; Layout.fillWidth: true; wrapMode: Text.WordWrap }

    footerItems: [
        Item { Layout.fillWidth: true },
        AppButton { text: "Cancel"; onClicked: dlg.close() },
        AppButton { text: "Save note"; variant: "filled"; tone: "blue"; loading: dlg.busy; onClicked: dlg.submit() }
    ]
}
