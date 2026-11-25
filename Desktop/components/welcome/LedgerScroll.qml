import QtQuick
import MainApp

// Ambient scrolling checkbook register behind the splash and sign-in card.
// Mirrors Web/src/components/splash/LedgerScroll.tsx: same placeholder rows,
// same two-line entry layout, same 18 px/s drift, same fade-in from black.
Item {
    id: root
    clip: true

    // true -> the overlay fades back to opaque (leaving the welcome flow).
    property bool exiting: false

    readonly property var baseRows: [
        { date: "03/02", checkNum: "",     reconciled: true,  payee: "Grocery Mart",      debit: "84.21",  credit: "",         amount: "-84.21",   category: "Food",               memo: "Weekly groceries", balance: "2,415.79" },
        { date: "03/04", checkNum: "",     reconciled: true,  payee: "Paycheck",          debit: "",       credit: "1,250.00", amount: "1,250.00", category: "",                   memo: "Biweekly pay",     balance: "3,665.79" },
        { date: "03/06", checkNum: "1042", reconciled: true,  payee: "Electric Co.",      debit: "112.40", credit: "",         amount: "-112.40",  category: "Utilities",          memo: "March bill",       balance: "3,553.39" },
        { date: "03/09", checkNum: "",     reconciled: true,  payee: "Gas Station",       debit: "38.75",  credit: "",         amount: "-38.75",   category: "Transportation",     memo: "Fill up",          balance: "3,514.64" },
        { date: "03/11", checkNum: "1043", reconciled: true,  payee: "Rent",              debit: "950.00", credit: "",         amount: "-950.00",  category: "Rent",               memo: "April rent",       balance: "2,564.64" },
        { date: "03/13", checkNum: "",     reconciled: false, payee: "Pharmacy",          debit: "22.14",  credit: "",         amount: "-22.14",   category: "Medical/Healthcare", memo: "Prescription",     balance: "2,542.50" },
        { date: "03/15", checkNum: "",     reconciled: false, payee: "Hardware Store",    debit: "64.99",  credit: "",         amount: "-64.99",   category: "Personal Spending",  memo: "Tools",            balance: "2,477.51" },
        { date: "03/18", checkNum: "1044", reconciled: false, payee: "Insurance Co.",     debit: "145.00", credit: "",         amount: "-145.00",  category: "Insurance",          memo: "Auto premium",     balance: "2,332.51" },
        { date: "03/21", checkNum: "",     reconciled: false, payee: "Diner",             debit: "18.40",  credit: "",         amount: "-18.40",   category: "Food",               memo: "Lunch",            balance: "2,314.11" },
        { date: "03/24", checkNum: "",     reconciled: false, payee: "Savings Transfer",  debit: "200.00", credit: "",         amount: "-200.00",  category: "Savings",            memo: "Monthly transfer", balance: "2,114.11" },
        { date: "03/27", checkNum: "",     reconciled: false, payee: "Streaming Service", debit: "15.99",  credit: "",         amount: "-15.99",   category: "Entertainment",      memo: "Subscription",     balance: "2,098.12" },
        { date: "03/29", checkNum: "",     reconciled: false, payee: "Paycheck",          debit: "",       credit: "1,250.00", amount: "1,250.00", category: "",                   memo: "Biweekly pay",     balance: "3,348.12" },
    ]

    // One entry = two 28px sub-rows (14px text, 20px line + 8px padding).
    readonly property int subRowHeight: 28
    readonly property int entryHeight: subRowHeight * 2
    readonly property real speed: 18                       // px per second
    readonly property int cycleHeight: baseRows.length * entryHeight

    // Column widths: date | check# | ✓ | payee/category | debit | credit | amount/balance
    readonly property int padX: 32
    readonly property int gap: 16
    readonly property var fixed: [64, 48, 32, 0, 80, 80, 96]
    readonly property int flexWidth: Math.max(80, width - 2 * padX - 6 * gap - 64 - 48 - 32 - 80 - 80 - 96)
    function colX(i) {
        let x = padX
        for (let c = 0; c < i; c++) x += (c === 3 ? flexWidth : fixed[c]) + gap
        return x
    }
    function colW(i) { return i === 3 ? flexWidth : fixed[i] }

    readonly property color muted: Theme.alpha(Theme.foregroundMuted, 0.4)

    component Cell: Text {
        property int col: 0
        property bool alignRight: false
        x: root.colX(col)
        width: root.colW(col)
        height: root.subRowHeight
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: alignRight ? Text.AlignRight : Text.AlignLeft
        elide: alignRight ? Text.ElideNone : Text.ElideRight
        color: root.muted
        font.family: Theme.fontFamilySans
        font.pixelSize: Theme.textMd
    }

    // Only enough entries to cover the window plus one full cycle; the column
    // slides up by exactly one cycle and jumps back, which is seamless because
    // the rows repeat every baseRows.length entries.
    Column {
        id: rows
        width: root.width

        NumberAnimation on y {
            from: 0; to: -root.cycleHeight
            duration: root.cycleHeight / root.speed * 1000
            loops: Animation.Infinite
            running: root.visible
        }

        Repeater {
            model: Math.ceil(root.height / root.entryHeight) + root.baseRows.length + 1
            delegate: Item {
                required property int index
                readonly property var row: root.baseRows[index % root.baseRows.length]
                readonly property bool negative: row.amount.startsWith("-")
                width: rows.width
                height: root.entryHeight

                // Line 1: date / check# / reconciled / payee / debit / credit / amount
                Item {
                    width: parent.width; height: root.subRowHeight
                    Cell { col: 0; text: row.date }
                    Cell { col: 1; text: row.checkNum }
                    Cell { col: 2; text: row.reconciled ? "✓" : ""; color: Theme.alpha(Theme.green, 0.5) }
                    Cell { col: 3; text: row.payee }
                    Cell { col: 4; text: row.debit; alignRight: true }
                    Cell { col: 5; text: row.credit; alignRight: true }
                    Cell { col: 6; text: row.amount; alignRight: true; color: Theme.alpha(negative ? Theme.red : Theme.green, 0.6) }
                }
                // Line 2 (shaded ledger line): category / memo / running balance
                Rectangle {
                    y: root.subRowHeight
                    width: parent.width; height: root.subRowHeight
                    color: Qt.rgba(1, 1, 1, 0.05)
                    Cell { col: 3; text: row.category; font.italic: true }
                    Cell { col: 4; width: 80 + root.gap + 80; text: row.memo; font.italic: true }
                    Cell { col: 6; text: row.balance; alignRight: true; color: Theme.alpha(Theme.foreground, 0.4) }
                }
            }
        }
    }

    // Starts opaque and slowly reveals the ledger; snaps back when exiting.
    Rectangle {
        anchors.fill: parent
        color: Theme.background
        opacity: 1
        Component.onCompleted: opacity = Qt.binding(() => root.exiting ? 1 : 0)
        Behavior on opacity {
            NumberAnimation { duration: root.exiting ? 500 : 5000; easing.type: Easing.InOutQuad }
        }
    }
}
