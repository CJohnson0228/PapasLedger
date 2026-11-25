import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Left navigation (Web: layouts/app/AppShell.tsx sidebar).
Rectangle {
    id: side
    property string page: "dashboard"
    property string accountId: ""
    signal navigate(string page, string accountId)
    signal addAccount()

    readonly property var accountIcons: ({
        checking: "landmark",
        savings: "piggy-bank",
        credit: "credit-card",
        cash: "banknote",
        investment: "trending-up",
        other: "wallet"
    })

    width: 256
    color: Theme.surface
    Rectangle {
        anchors.right: parent.right;
        width: 1;
        height: parent.height;
        color: Theme.border
    }

    component NavItem: Rectangle {
        id: item
        property string iconName
        property string label
        property bool active: false
        property color iconColor: Theme.foregroundMuted
        property string trailing: ""
        property color trailingColor: Theme.foregroundMuted
        signal clicked()
        Layout.fillWidth: true
        height: 36;
        radius: Theme.radiusSm
        color: active ? Theme.active : ma.containsMouse ? Theme.elevated : "transparent"
        RowLayout {
            anchors.fill: parent;
            anchors.leftMargin: 12;
            anchors.rightMargin: 10;
            spacing: 12
            Icon {
                name: item.iconName;
                size: 17;
                color: item.active ? Theme.foreground : item.iconColor
            }
            Text {
                text: item.label;
                color: item.active || ma.containsMouse ? Theme.foreground : Theme.foregroundMuted;
                elide: Text.ElideRight
                Layout.fillWidth: true;
                font.family: Theme.fontFamilySans;
                font.pixelSize: Theme.textSm + 1
            }
            Text {
                visible: item.trailing !== "";
                text: item.trailing;
                color: item.trailingColor
                font.family: Theme.fontFamilySans;
                font.pixelSize: Theme.textXs;
                font.features: ({ "tnum": 1 }) 
            }
        }
        MouseArea {
            id: ma;
            anchors.fill: parent;
            hoverEnabled: true;
            cursorShape: Qt.PointingHandCursor;
            onClicked: item.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        anchors.rightMargin: 13
        spacing: 2

        RowLayout {
            Layout.preferredHeight: 44; Layout.leftMargin: 8; spacing: 10
            Rectangle {
                width: 32;
                height: 32;
                radius: Theme.radiusMd - 2;
                color: Theme.blue

                Icon {
                    anchors.centerIn: parent;
                    name: "book-open";
                    size: 17;
                    color: Theme.foreground
                }
            }
            Text {
                text: "Papa's Ledger";
                color: Theme.foreground;
                font.family: Theme.fontFamilyTitle;
                font.pixelSize: 15;
                font.weight: Font.DemiBold;
                font.letterSpacing: 0.5
            }
        }
        Item { height: 8 }
        NavItem {
            iconName: "layout-dashboard";
            label: "Dashboard";
            active: side.page === "dashboard";
            onClicked: side.navigate("dashboard", "")
        }

        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: 18; Layout.leftMargin: 8
            Text { text: "ACCOUNTS"; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs - 1; font.letterSpacing: 1; Layout.fillWidth: true }
            IconButton { iconName: "plus"; iconSize: 14; tip: "Add account"; onClicked: side.addAccount() }
        }
        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 320)
            clip: true; spacing: 2
            model: Store.activeAccounts()
            delegate: NavItem {
                required property var modelData
                width: ListView.view.width
                iconName: side.accountIcons[modelData.kind] || "wallet"
                iconColor: modelData.color
                label: modelData.name
                trailing: Fmt.money(modelData.current_balance)
                trailingColor: modelData.current_balance < 0 ? Theme.red : Theme.foregroundMuted
                active: side.page === "account" && side.accountId === modelData.id
                onClicked: side.navigate("account", modelData.id)
            }
        }
        Text {
            visible: Store.loaded && Store.accounts.length === 0
            Layout.leftMargin: 12; text: "+ Add your first account"; color: Theme.blue
            font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: side.addAccount() }
        }
        Rectangle { visible: Store.accounts.length > 0; Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8; Layout.topMargin: 6; height: 1; color: Theme.border }
        RowLayout {
            visible: Store.accounts.length > 0
            Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 10; Layout.topMargin: 4
            Text { text: "Total"; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs; Layout.fillWidth: true }
            MoneyText { value: Store.totalBalance(); font.pixelSize: Theme.textXs }
        }

        Item { height: 20 }
        NavItem { iconName: "target"; label: "Budgets"; active: side.page === "budgets"; onClicked: side.navigate("budgets", "") }
        NavItem { iconName: "chart-column"; label: "Reports"; active: side.page === "reports"; onClicked: side.navigate("reports", "") }
        NavItem { iconName: "tag"; label: "Categories"; active: side.page === "categories"; onClicked: side.navigate("categories", "") }
        NavItem { iconName: "upload"; label: "Import backup"; active: side.page === "import"; onClicked: side.navigate("import", "") }
        NavItem { iconName: "settings"; label: "Settings"; active: side.page === "settings"; onClicked: side.navigate("settings", "") }

        Item { Layout.fillHeight: true }

        Paper {
            Layout.fillWidth: true; height: 56; radius: Theme.radiusMd
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 10
                Rectangle {
                    width: 32; height: 32; radius: 16
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.blue } GradientStop { position: 1; color: Theme.purple } }
                    Text { anchors.centerIn: parent; text: (Supabase.displayName || "?").charAt(0).toUpperCase(); color: Theme.foreground
                           font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.DemiBold }
                }
                Column {
                    Layout.fillWidth: true
                    Text { width: parent.width; text: Supabase.displayName; color: Theme.foreground; elide: Text.ElideRight; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                    Text { width: parent.width; text: Supabase.email; color: Theme.foregroundSubtle; elide: Text.ElideRight; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs - 1 }
                }
                IconButton { iconName: "log-out"; tip: "Sign out"; onClicked: Supabase.signOut() }
            }
        }
    }
}
