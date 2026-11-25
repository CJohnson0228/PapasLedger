import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Edit categories (Web: routes/app/Categories.tsx).
ScrollView {
    id: page
    contentWidth: availableWidth
    clip: true
    readonly property var swatches: ["#3c70f0", "#8b6cf6", "#1fd67f", "#e2b714", "#fe8b4c", "#f0506e", "#22c3d6", "#e45fb0", "#a3d93b", "#2bb39a", "#6366f1", "#94a3b8", "#f59e0b", "#5fd1a8"]

    ColumnLayout {
        width: Math.min(page.availableWidth - 48, 960); x: 24; y: 20
        spacing: 16
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Categories are shared by every account. Archived ones stay on old entries but are hidden from pickers."
                   color: Theme.foregroundMuted; wrapMode: Text.WordWrap; Layout.fillWidth: true; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
            AppButton { text: "New category"; iconName: "plus"; variant: "filled"; tone: "blue"; onClicked: dlg.openFor(null) }
        }
        Repeater {
            model: [{ kind: "expense", title: "Spending" }, { kind: "income", title: "Income" }]
            delegate: Card {
                required property var modelData
                readonly property var items: Store.categories.filter(c => c.kind === modelData.kind)
                Layout.fillWidth: true
                Layout.preferredHeight: 60 + Math.ceil(items.length / 2) * 46
                title: modelData.title; flushBody: true
                GridLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    columns: 2; columnSpacing: 4; rowSpacing: 2
                    Repeater {
                        model: parent.parent.parent.items
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; height: 44; radius: Theme.radiusSm
                            color: cm.containsMouse ? Theme.elevated : "transparent"
                            opacity: modelData.archived ? 0.5 : 1
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 10; spacing: 12
                                Rectangle { width: 32; height: 32; radius: Theme.radiusSm; color: Theme.alpha(modelData.color, 0.14)
                                            Icon { anchors.centerIn: parent; name: modelData.icon; size: 15; color: modelData.color } }
                                Text { text: modelData.name; color: Theme.foreground; Layout.fillWidth: true; elide: Text.ElideRight; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm + 1 }
                                Text { visible: modelData.archived; text: "Archived"; color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
                                Icon { name: "pencil"; size: 13; color: Theme.foregroundSubtle }
                            }
                            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dlg.openFor(modelData) }
                        }
                    }
                }
            }
        }
        Item { height: 8 }
    }

    Modal {
        id: dlg
        property var category: null
        property string color: page.swatches[0]
        property string icon: "tag"
        property bool archived: false
        property string error: ""
        title: category ? "Edit category" : "New category"

        function openFor(c) {
            category = c; error = ""
            nameField.text = c ? c.name : ""
            kindBox.selectValue(c ? c.kind : "expense")
            color = c ? c.color : page.swatches[0]
            icon = c ? c.icon : "tag"
            archived = c ? c.archived : false
            open(); nameField.forceActiveFocus()
        }
        function submit() {
            if (!nameField.text.trim()) return error = "Give it a name."
            const row = { name: nameField.text.trim(), kind: kindBox.currentValue, color: color, icon: icon, archived: archived }
            const done = (err) => { if (err) error = err; else close() }
            if (category) Supabase.update("categories", "id=eq." + category.id, row, done)
            else Supabase.insert("categories", row, done)
        }

        RowLayout {
            Layout.fillWidth: true; spacing: 14
            FormField { label: "Name"; Layout.fillWidth: true; AppTextField { id: nameField; maximumLength: 60 } }
            FormField { label: "Type"; Layout.fillWidth: true; AppComboBox { id: kindBox; model: [{ value: "expense", text: "Spending" }, { value: "income", text: "Income" }] } }
        }
        FormField {
            label: "Color"; Layout.fillWidth: true
            Flow {
                spacing: 6
                Repeater {
                    model: page.swatches
                    delegate: Rectangle {
                        required property string modelData
                        width: 26; height: 26; radius: 13; color: modelData
                        border.width: dlg.color === modelData ? 2 : 0; border.color: Theme.foreground
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dlg.color = modelData }
                    }
                }
            }
        }
        FormField {
            label: "Icon"; Layout.fillWidth: true
            Grid {
                columns: 10; spacing: 4
                Repeater {
                    model: Theme.categoryIcons
                    delegate: Rectangle {
                        required property string modelData
                        width: 40; height: 36; radius: Theme.radiusSm
                        color: dlg.icon === modelData ? Theme.active : im.containsMouse ? Theme.elevated : "transparent"
                        border.color: dlg.icon === modelData ? Theme.borderStrong : "transparent"
                        Icon { anchors.centerIn: parent; name: modelData; size: 16; color: dlg.icon === modelData ? dlg.color : Theme.foregroundMuted }
                        MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dlg.icon = modelData }
                    }
                }
            }
        }
        CheckBox {
            visible: !!dlg.category
            checked: dlg.archived
            onToggled: dlg.archived = checked
            text: "Archived (hide from pickers)"
            contentItem: Text { text: parent.text; leftPadding: parent.indicator.width + 8; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm; verticalAlignment: Text.AlignVCenter }
        }
        Text { visible: dlg.error !== ""; text: dlg.error; color: Theme.red; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }

        footerItems: [
            AppButton { visible: !!dlg.category; text: "Delete"; iconName: "trash-2"; tone: "red"; onClicked: confirm.open() },
            Item { Layout.fillWidth: true },
            AppButton { text: "Cancel"; onClicked: dlg.close() },
            AppButton { text: "Save"; variant: "filled"; tone: "blue"; onClicked: dlg.submit() }
        ]
    }
    ConfirmDialog {
        id: confirm
        title: dlg.category ? "Delete “" + dlg.category.name + "”?" : ""
        danger: true; confirmText: "Delete"
        message: "Entries in this category become Uncategorized, and any budgets for it are removed. To keep history tidy, consider archiving instead."
        onConfirmed: Supabase.remove("categories", "id=eq." + dlg.category.id, (err) => { if (err) error = err; else { close(); dlg.close() } })
    }
}
