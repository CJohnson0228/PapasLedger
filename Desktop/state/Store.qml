pragma Singleton
import QtQuick
import MainApp

// App-wide cache of accounts + categories, and a `revision` counter that bumps
// whenever data changes anywhere (this app, the web app via Realtime, ...).
// Views bind their fetches to `revision` to stay current.
QtObject {
    id: store

    property var accounts: []
    property var categories: []
    property int revision: 0
    property bool loaded: false

    signal error(string message)

    function account(id) {
        for (let i = 0; i < accounts.length; ++i) if (accounts[i].id === id) return accounts[i]
        return null
    }
    function category(id) {
        for (let i = 0; i < categories.length; ++i) if (categories[i].id === id) return categories[i]
        return null
    }
    function activeAccounts() { return accounts.filter(a => !a.archived) }
    function totalBalance() { return activeAccounts().reduce((s, a) => s + Number(a.current_balance || 0), 0) }

    function refresh() {
        if (!Supabase.signedIn) { accounts = []; categories = []; loaded = false; return }
        Supabase.select("account_summaries", "select=*&order=sort_order,name", (err, rows) => {
            if (err) return store.error(err)
            store.accounts = rows
            store.loaded = true
        })
        Supabase.select("categories", "select=*&order=sort_order,name", (err, rows) => {
            if (err) return store.error(err)
            store.categories = rows
        })
        revision++
    }

    property Timer _debounce: Timer { interval: 200; onTriggered: store.refresh() }

    property Connections _session: Connections {
        target: Supabase
        function onSessionChanged() { store.refresh() }
        function onDataChanged(table) { store._debounce.restart() }
    }
}
