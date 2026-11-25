import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Register notes list (Web: ledger/NotesPanel.tsx).
Card {
    id: card
    property var account: null
    property var notes: []
    title: "Register notes"
    iconName: "notebook-pen"
    flushBody: true

    function load() {
        if (!account) return
        Supabase.select("reconciliation_notes", "select=*&account_id=eq." + account.id + "&order=noted_on.desc,created_at.desc",
                        (err, rows) => { if (!err) card.notes = rows })
    }
    onAccountChanged: load()
    Component.onCompleted: load()
    Connections { target: Store; function onRevisionChanged() { card.load() } }

    actions: [
        AppButton { size: "sm"; iconName: "info"; text: "How it works"; onClicked: help.open() },
        AppButton { size: "sm"; iconName: "plus"; text: "Add note"; variant: "filled"; tone: "blue"; onClicked: noteDialog.openFor(card.account) }
    ]

    EmptyState {
        anchors.centerIn: parent; visible: card.notes.length === 0
        iconName: "notebook-pen"; title: "No register notes yet"
        message: "When your bank statement arrives, add a note to compare it with your register."
    }

    ColumnLayout {
        anchors.fill: parent; spacing: 0; visible: card.notes.length > 0
        readonly property var widths: [0.2, 0.2, 0.2, 0.2, 0.2]
        Row {
            Layout.fillWidth: true; height: 34
            Repeater {
                model: ["Date", "Checkbook", "Outstanding", "Bank", "Difference"]
                delegate: Text {
                    required property string modelData; required property int index
                    width: (card.width - 56) / 5; height: 34; leftPadding: 16; rightPadding: 16
                    horizontalAlignment: index === 0 ? Text.AlignLeft : Text.AlignRight; verticalAlignment: Text.AlignVCenter
                    text: modelData; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            model: card.notes
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; height: 42
                color: nh.hovered ? Theme.alpha(Theme.elevated, 0.6) : "transparent"
                HoverHandler { id: nh }
                Row {
                    height: parent.height
                    readonly property real cw: (card.width - 56) / 5
                    Text { width: parent.cw; height: parent.height; leftPadding: 16; verticalAlignment: Text.AlignVCenter; text: Fmt.date(modelData.noted_on)
                           color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1 }
                    MoneyText { width: parent.cw; height: parent.height; rightPadding: 16; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; value: modelData.checkbook_balance }
                    MoneyText { width: parent.cw; height: parent.height; rightPadding: 16; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; value: modelData.outstanding_total }
                    MoneyText { width: parent.cw; height: parent.height; rightPadding: 16; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; value: modelData.bank_balance }
                    Item {
                        width: parent.cw; height: parent.height
                        Rectangle {
                            anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                            width: dt.implicitWidth + 12; height: 22; radius: 4
                            color: modelData.difference === 0 ? "transparent" : Theme.alpha(modelData.difference > 0 ? Theme.green : Theme.red, 0.12)
                            Text { id: dt; anchors.centerIn: parent; text: (modelData.difference === 0 ? "✓ " : "") + Fmt.money(modelData.difference)
                                   color: modelData.difference === 0 ? Theme.foregroundMuted : modelData.difference > 0 ? Theme.green : Theme.red
                                   font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; font.weight: Font.Medium; font.features: ({ "tnum": 1 }) }
                        }
                    }
                    IconButton { anchors.verticalCenter: parent.verticalCenter; visible: nh.hovered; iconName: "trash-2"; iconSize: 14
                                 hoverColor: Theme.red; hoverBackground: Theme.alpha(Theme.red, 0.12); tip: "Delete note"
                                 onClicked: { confirm.note = modelData; confirm.open() } }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.alpha(Theme.border, 0.6) }
            }
        }
    }

    NoteDialog { id: noteDialog }
    ConfirmDialog {
        id: confirm
        property var note: null
        title: "Delete this note?"; danger: true; confirmText: "Delete"
        message: note ? "Register note from " + Fmt.date(note.noted_on) + " will be removed." : ""
        onConfirmed: Supabase.remove("reconciliation_notes", "id=eq." + note.id, (err) => { if (err) error = err; else close() })
    }
    Modal {
        id: help
        title: "Register notes"
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap; textFormat: Text.StyledText
            color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; lineHeight: 1.35
            text: "When you add a note, the <b>Checkbook balance</b> is filled in with the account’s current balance, and <b>Outstanding</b> with the total of every entry you haven’t ticked as reconciled. You can change either before saving.<br><br>" +
                  "Type in the <b>Bank balance</b> from your statement. The <b>Difference</b> is Checkbook + Outstanding − Bank:<br><br>" +
                  "<font color='" + Theme.green + "'><b>Green:</b> your register shows more than the bank.</font><br>" +
                  "<font color='" + Theme.red + "'><b>Red:</b> the bank shows more than your register.</font><br>" +
                  "<b>$0.00</b> means everything matches."
        }
        footerItems: [ Item { Layout.fillWidth: true }, AppButton { text: "Got it"; variant: "filled"; tone: "blue"; onClicked: help.close() } ]
    }
}
