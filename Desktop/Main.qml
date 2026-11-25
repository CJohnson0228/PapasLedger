import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

ApplicationWindow {
    id: window
    width: 1440
    height: 900
    minimumWidth: 1100
    minimumHeight: 680
    visible: true
    title: "Papa's Ledger"
    color: Theme.background
    font.family: Theme.fontFamilySans

    property string page: "dashboard"
    property string accountId: ""

    function navigate(p, id) { page = p; accountId = id || "" }

    readonly property var titles: ({ dashboard: "Dashboard", account: "Account", budgets: "Budgets", reports: "Reports",
                                     categories: "Categories", import: "Import backup", settings: "Settings" })

    // Splash + sign-in (shared scrolling-ledger background). Replays the splash
    // on launch; after signing out it goes straight to the sign-in card.
    property bool entered: false
    property bool signedOutOnce: false
    Loader {
        id: welcome
        anchors.fill: parent
        z: 1
        active: !window.entered
        focus: active
        sourceComponent: Welcome {
            startStage: window.signedOutOnce ? "auth" : "splash"
            onEntered: window.entered = true
        }
    }
    // Dev/screenshot hooks
    function welcomeBegin() { if (welcome.item) welcome.item.begin() }
    function welcomeToggle() { if (welcome.item) welcome.item.toggleMode() }
    function welcomeSignIn(email, password) { if (welcome.item) welcome.item.signInWith(email, password) }

    RowLayout {
        anchors.fill: parent
        visible: window.entered && Supabase.signedIn
        spacing: 0

        Sidebar {
            Layout.fillHeight: true
            page: window.page
            accountId: window.accountId
            onNavigate: (p, id) => window.navigate(p, id)
            onAddAccount: accountDialog.openFor(null)
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            Header { Layout.fillWidth: true; title: window.titles[window.page] || "" }
            Loader {
                id: pageLoader
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: Supabase.signedIn
                sourceComponent: ({ dashboard: dashboardPage, account: ledgerPage, budgets: budgetsPage, reports: reportsPage,
                                    categories: categoriesPage, import: importPage, settings: settingsPage })[window.page]
            }
            Footer { Layout.fillWidth: true }
        }
    }

    Component { id: dashboardPage; Dashboard { onNavigate: (p, id) => window.navigate(p, id); onAddAccount: accountDialog.openFor(null) } }
    Component { id: ledgerPage; Ledger { objectName: "ledgerPage"; accountId: window.accountId; onAccountDeleted: window.navigate("dashboard", ""); onNavigate: (p, id) => window.navigate(p, id) } }
    Component { id: budgetsPage; BudgetsPage {} }
    Component { id: reportsPage; ReportsPage { onNavigate: (p, id) => window.navigate(p, id) } }
    Component { id: categoriesPage; CategoriesPage {} }
    Component { id: importPage; ImportPage { onNavigate: (p, id) => window.navigate(p, id) } }
    Component { id: settingsPage; SettingsPage {} }

    AccountDialog { id: accountDialog; objectName: "accountDialog"; onCreated: (id) => window.navigate("account", id) }

    Connections {
        target: Supabase
        function onSessionChanged() {
            if (Supabase.signedIn) return
            window.navigate("dashboard", "")
            if (window.entered) { window.signedOutOnce = true; window.entered = false }
        }
    }
}
