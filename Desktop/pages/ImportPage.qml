import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import MainApp

// Import a 2022 Papa's Ledger backup (Web: routes/app/Import.tsx).
// The server runs a full dry run first; the preview is exactly what will be written.
ScrollView {
    id: page
    signal navigate(string page, string accountId)
    contentWidth: availableWidth
    clip: true

    property string step: "pick"      // pick | checking | preview | done
    property var payload: null
    property string fileName: ""
    property var summary: null
    property string error: ""
    property bool busy: false
    property var imports: []

    function loadImports() {
        Supabase.select("legacy_imports", "select=id,file_name,summary,imported_at&order=imported_at.desc", (e, d) => { if (!e) page.imports = d })
    }
    function handleFile(url) {
        error = ""
        fileName = Supabase.fileName(url)
        const text = Supabase.readTextFile(url)
        const parsed = text ? Supabase.parseJson(text) : undefined
        if (parsed === undefined || parsed === null) { error = "“" + fileName + "” isn’t a readable backup file (it’s not valid JSON)."; return }
        payload = parsed
        step = "checking"
        Supabase.rpc("import_legacy_backup", { p_payload: payload, p_file_name: fileName, p_timezone: Supabase.systemTimeZone(), p_dry_run: true }, (err, s) => {
            if (err) { step = "pick"; error = err; return }
            summary = s; step = "preview"
        })
    }
    function commit() {
        busy = true; error = ""
        Supabase.rpc("import_legacy_backup", { p_payload: payload, p_file_name: fileName, p_timezone: Supabase.systemTimeZone(), p_dry_run: false }, (err, s) => {
            busy = false
            if (err) { error = err; return }
            summary = s; step = "done"; payload = null
        })
    }
    Component.onCompleted: loadImports()
    Connections { target: Store; function onRevisionChanged() { page.loadImports() } }

    FileDialog {
        id: picker
        title: "Select Papa's Ledger backup"
        nameFilters: ["Papa's Ledger backups (*.json)", "All files (*)"]
        onAccepted: page.handleFile(selectedFile)
    }

    ColumnLayout {
        width: Math.min(page.availableWidth - 48, 1000); x: 24; y: 20
        spacing: 16

        // ---- pick
        Card {
            visible: page.step === "pick" || page.step === "checking"
            Layout.fillWidth: true; Layout.preferredHeight: 330 + (page.error ? 30 : 0)
            title: "Import from the old Papa’s Ledger"; iconName: "upload"
            ColumnLayout {
                anchors.fill: parent; spacing: 14
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap; textFormat: Text.StyledText
                    color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1
                    text: "In the old app, use <b>Save Backup</b> from the menu. It creates a file named like <b>papasledgerBackup11242026-1830.json</b>. Choose that file here. Nothing is saved until you’ve reviewed it and clicked Import."
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: Theme.radiusLg
                    color: dz.containsMouse || drop.containsDrag ? Theme.alpha(Theme.blue, 0.05) : "transparent"
                    border.width: 2; border.color: dz.containsMouse || drop.containsDrag ? Theme.alpha(Theme.blue, 0.6) : Theme.borderStrong
                    Column {
                        anchors.centerIn: parent; spacing: 10
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 48; height: 48; radius: 24; color: Theme.alpha(Theme.blue, 0.15)
                                    Icon { anchors.centerIn: parent; name: "file-json"; size: 22; color: Theme.blue } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: page.step === "checking" ? "Checking the file…" : "Choose a backup file or drop it here"
                               color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.Medium }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: ".json files from Papa’s Ledger (2022)"; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                    }
                    MouseArea { id: dz; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: page.step === "pick"; onClicked: picker.open() }
                    DropArea { id: drop; anchors.fill: parent; onDropped: (d) => { if (d.hasUrls) page.handleFile(d.urls[0]) } }
                }
                Text { visible: page.error !== ""; text: page.error; color: Theme.red; wrapMode: Text.WordWrap; Layout.fillWidth: true; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
            }
        }

        // ---- preview
        Card {
            visible: page.step === "preview" && !!page.summary
            Layout.fillWidth: true
            Layout.preferredHeight: 200 + (page.summary ? page.summary.accounts.length * 40 : 0)
            title: "Review: " + page.fileName; iconName: "eye"
            actions: [ Text { text: page.summary ? "Dates read in " + page.summary.timezone : ""; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs } ]
            ColumnLayout {
                anchors.fill: parent; spacing: 12
                RowLayout {
                    Layout.fillWidth: true; spacing: 12
                    Repeater {
                        model: page.summary ? [["Accounts", page.summary.totals.accounts], ["Entries", page.summary.totals.transactions],
                                               ["Register notes", page.summary.totals.notes], ["Combined balance", Fmt.money(page.summary.totals.ending_balance)]] : []
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; height: 60; radius: Theme.radiusMd; color: Theme.elevated
                            Column { x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text { text: modelData[0]; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                                Text { text: modelData[1]; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textLg; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) } }
                        }
                    }
                }
                Repeater {
                    model: page.summary ? page.summary.accounts : []
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true; height: 34; spacing: 12
                        Text { text: modelData.name + (modelData.name !== modelData.original_name ? "  <font color='" + Theme.orange + "'>(renamed)</font>" : "")
                               textFormat: Text.StyledText; color: Theme.foreground; Layout.preferredWidth: 220; elide: Text.ElideRight; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1; font.weight: Font.Medium }
                        Text { text: "Opened " + Fmt.date(modelData.opening_date) + " with " + Fmt.money(modelData.opening_balance); color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; Layout.fillWidth: true }
                        Text { text: modelData.transactions + " entries" + (modelData.skipped ? " (−" + modelData.skipped + ")" : "") + " · " + modelData.notes + " notes"
                               color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                        MoneyText { value: modelData.ending_balance; font.weight: Font.Medium; Layout.preferredWidth: 120; horizontalAlignment: Text.AlignRight; color: modelData.ending_balance < 0 ? Theme.red : Theme.foreground }
                    }
                }
            }
        }
        Card {
            visible: page.step === "preview" && !!page.summary && (page.summary.warnings.length > 0 || page.summary.new_categories.length > 0)
            Layout.fillWidth: true
            Layout.preferredHeight: 64 + (page.summary ? (page.summary.warnings.length + (page.summary.new_categories.length ? 1 : 0)) * 28 : 0)
            title: "Things to know"; iconName: "info"
            Column {
                anchors.fill: parent; spacing: 6
                Text { visible: page.summary && page.summary.new_categories.length > 0; width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.StyledText
                       text: page.summary ? "New categories will be created: <b>" + page.summary.new_categories.join(", ") + "</b>." : ""
                       color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                Repeater {
                    model: page.summary ? page.summary.warnings : []
                    delegate: Text { required property var modelData; width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.StyledText
                        text: "<font color='" + Theme.orange + "'>●</font> <b>" + modelData.account + ":</b> <font color='" + Theme.foregroundMuted + "'>" + modelData.message + "</font>"
                        color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                }
            }
        }
        RowLayout {
            visible: page.step === "preview"
            Layout.fillWidth: true
            Text { visible: page.error !== ""; text: page.error; color: Theme.red; Layout.fillWidth: true; wrapMode: Text.WordWrap; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
            Item { Layout.fillWidth: page.error === "" }
            AppButton { text: "Choose a different file"; onClicked: { page.step = "pick"; page.error = "" } }
            AppButton { text: page.summary ? "Import " + page.summary.totals.accounts + " account" + (page.summary.totals.accounts === 1 ? "" : "s") : ""
                        iconName: "check"; variant: "filled"; tone: "blue"; loading: page.busy; onClicked: page.commit() }
        }

        // ---- done
        Paper {
            visible: page.step === "done"
            Layout.fillWidth: true; Layout.preferredHeight: 240
            ColumnLayout {
                anchors.centerIn: parent; spacing: 12
                Rectangle { Layout.alignment: Qt.AlignHCenter; width: 48; height: 48; radius: 24; color: Theme.alpha(Theme.green, 0.15)
                            Icon { anchors.centerIn: parent; name: "circle-check"; size: 24; color: Theme.green } }
                Text { Layout.alignment: Qt.AlignHCenter; text: "Import complete"; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textLg; font.weight: Font.DemiBold }
                Text { Layout.alignment: Qt.AlignHCenter; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm
                       text: page.summary ? page.summary.totals.accounts + " accounts, " + page.summary.totals.transactions + " entries and " + page.summary.totals.notes + " register notes were added." : "" }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    AppButton { text: "Go to dashboard"; variant: "filled"; tone: "blue"; onClicked: page.navigate("dashboard", "") }
                    AppButton { text: "Import another file"; onClicked: page.step = "pick" }
                }
            }
        }

        // ---- history
        Card {
            visible: page.imports.length > 0
            Layout.fillWidth: true; Layout.preferredHeight: 64 + page.imports.length * 52
            title: "Past imports"; iconName: "receipt"; flushBody: true
            Column {
                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                Repeater {
                    model: page.imports
                    delegate: RowLayout {
                        required property var modelData
                        width: parent.width; height: 52; spacing: 12
                        Icon { Layout.leftMargin: 8; name: "file-json"; size: 16 }
                        Column {
                            Layout.fillWidth: true
                            Text { text: modelData.file_name || "Backup"; color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1 }
                            Text { text: new Date(modelData.imported_at).toLocaleString() + " · " + modelData.summary.accounts.map(a => a.name).join(", ")
                                   color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                        }
                        AppButton { size: "sm"; iconName: "undo-2"; text: "Undo"; tone: "red"; onClicked: { undo.target = modelData; undo.error = ""; undo.open() } }
                    }
                }
            }
        }
        Item { height: 8 }
    }

    ConfirmDialog {
        id: undo
        property var target: null
        title: "Undo this import?"; danger: true; confirmText: "Remove imported accounts"
        message: target ? "Every account created by <b>" + (target.file_name || "this import") + "</b> will be deleted, including any entries you’ve added to them since. Categories are kept." : ""
        onConfirmed: { busy = true; Supabase.rpc("undo_legacy_import", { p_import_id: target.id }, (err) => { busy = false; if (err) error = err; else close() }) }
    }
}
