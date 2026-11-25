import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import MainApp

// Profile, password, session (Web: routes/app/Settings.tsx).
ScrollView {
    id: page
    contentWidth: availableWidth
    clip: true
    property var profile: null
    property string msg: ""
    property string pwMsg: ""

    Component.onCompleted: Supabase.select("profiles", "select=*", (e, d) => {
        if (e || !d.length) return
        page.profile = d[0]
        nameField.text = d[0].display_name || ""
        tzField.text = d[0].timezone
    })

    ColumnLayout {
        width: Math.min(page.availableWidth - 48, 680); x: 24; y: 20
        spacing: 16
        Card {
            Layout.fillWidth: true; Layout.preferredHeight: 330
            title: "Profile"; iconName: "user"
            ColumnLayout {
                anchors.fill: parent; spacing: 14
                FormField { label: "Email"; Layout.fillWidth: true; AppTextField { text: Supabase.email; enabled: false } }
                FormField { label: "Display name"; Layout.fillWidth: true; AppTextField { id: nameField; maximumLength: 80 } }
                FormField { label: "Time zone"; hint: "Used to read dates from old backup files (e.g. America/Chicago). This computer: " + Supabase.systemTimeZone()
                            Layout.fillWidth: true; AppTextField { id: tzField } }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Text { text: page.msg; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                    AppButton {
                        text: "Save"; variant: "filled"; tone: "blue"
                        onClicked: {
                            page.msg = ""
                            Supabase.update("profiles", "id=eq." + Supabase.userId, { display_name: nameField.text.trim() || null, timezone: tzField.text.trim() || "UTC" }, (err) => {
                                if (err) { page.msg = err; return }
                                Supabase.updateUser({ data: { display_name: nameField.text.trim() } }, (e2) => page.msg = e2 ? e2 : "Saved.")
                            })
                        }
                    }
                }
            }
        }
        Card {
            Layout.fillWidth: true; Layout.preferredHeight: 150
            title: "Password"; iconName: "key-round"
            ColumnLayout {
                anchors.fill: parent
                RowLayout {
                    Layout.fillWidth: true; spacing: 12
                    FormField { label: "New password"; Layout.fillWidth: true; AppTextField { id: pw; echoMode: TextInput.Password } }
                    AppButton {
                        Layout.alignment: Qt.AlignBottom; text: "Change password"; variant: "outlined"
                        onClicked: {
                            if (pw.text.length < 8) { page.pwMsg = "Use at least 8 characters."; return }
                            Supabase.updateUser({ password: pw.text }, (err) => { page.pwMsg = err ? err : "Password changed."; if (!err) pw.text = "" })
                        }
                    }
                }
                Text { visible: page.pwMsg !== ""; text: page.pwMsg; color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
            }
        }
        Card {
            Layout.fillWidth: true; Layout.preferredHeight: 110
            title: "Session"; iconName: "log-out"
            RowLayout {
                anchors.fill: parent
                Text { text: "Your data lives in your Papa’s Ledger account and is the same on this app and the web."
                       color: Theme.foregroundMuted; wrapMode: Text.WordWrap; Layout.fillWidth: true; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textSm }
                AppButton { text: "Sign out"; iconName: "log-out"; tone: "red"; onClicked: Supabase.signOut() }
            }
        }
    }
}
