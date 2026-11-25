import QtQuick
import QtQuick.Layouts
import MainApp

// Splash + sign-in, sharing one scrolling-ledger background, same timings as
// the web app (Web: routes/Splash.tsx, layouts/auth/AuthLayout.tsx,
// layouts/welcome/WelcomeLayout.tsx).
//
//   splash: title spins in (3s) -> subtitle (1.2s) -> "Begin" fades in.
//   Begin:  button fades, subtitle then title spin away -> sign-in card,
//           or straight into the app when a saved session was restored.
//   auth:   card fades in, "Login"/"Register" subtitle spins, form fades.
//   done:   background fades to black, then `entered()` is emitted.
Item {
    id: root
    focus: true

    // "splash" on launch; "auth" after signing out (no need to replay the splash).
    property string startStage: "splash"
    property string stage: startStage
    property string mode: "login"          // login | register
    property bool exiting: false

    signal entered()

    // Splash timings (ms)
    readonly property int titleMs: 3000
    readonly property int subtitleMs: 1200
    readonly property int buttonDelayMs: 400
    readonly property int exitButtonMs: 250
    readonly property int subtitleExitMs: 700
    readonly property int titleExitMs: 1100
    // Auth timings (ms)
    readonly property int cardFadeMs: 500
    readonly property int authSubtitleMs: 700
    readonly property int authSubtitleExitMs: 450
    readonly property int formFadeMs: 300
    readonly property int backgroundExitMs: 500

    function later(ms, fn) {
        const t = Qt.createQmlObject("import QtQuick; Timer { repeat: false }", root)
        t.interval = ms
        t.triggered.connect(() => { fn(); t.destroy() })
        t.start()
    }

    // ---- splash ---------------------------------------------------------
    property bool beginShown: false
    property bool leavingSplash: false

    function begin() {
        if (leavingSplash || stage !== "splash") return
        leavingSplash = true
        beginShown = false
        later(exitButtonMs, () => {
            splashSubtitle.play(true)
            later(subtitleExitMs, () => {
                splashTitle.play(true)
                later(titleExitMs, () => {
                    if (Supabase.signedIn) finish()
                    else showAuth()
                })
            })
        })
    }

    // ---- auth -----------------------------------------------------------
    property bool cardShown: false
    property bool contentShown: false
    property bool formShown: false
    property bool switching: false

    function showAuth() {
        stage = "auth"
        later(20, () => cardShown = true)
        later(cardFadeMs, () => {
            contentShown = true
            formShown = true
            authSubtitle.play(false)
            emailField.forceActiveFocus()
        })
    }

    function toggleMode() {
        if (switching) return
        switching = true
        formShown = false
        authSubtitle.play(true)
        later(authSubtitleExitMs, () => {
            mode = mode === "login" ? "register" : "login"
            error = ""; info = ""
            authSubtitle.play(false)
            formShown = true
            switching = false
            ;(mode === "register" ? firstField : emailField).forceActiveFocus()
        })
    }

    function finish() {
        exiting = true
        later(backgroundExitMs, () => root.entered())
    }

    // ---- sign in / register ---------------------------------------------
    property string error: ""
    property string info: ""
    property bool busy: false

    function submit() {
        if (busy) return
        error = ""; info = ""
        const email = emailField.text.trim()
        if (!email || !passwordField.text) return error = "Enter your email and password."
        if (mode === "register") {
            if (passwordField.text.length < 8) return error = "Use a password with at least 8 characters."
            if (passwordField.text !== confirmField.text) return error = "The passwords don’t match."
            busy = true
            const first = firstField.text.trim(), last = lastField.text.trim()
            Supabase.signUp(email, passwordField.text,
                            { first_name: first, last_name: last, display_name: [first, last].filter(s => s).join(" ") },
                            (err, data) => {
                if (err) { busy = false; return error = err }
                if (data && data.confirmEmail) { busy = false; return info = "Check your email to confirm your account, then sign in." }
                Supabase.update("profiles", "id=eq." + Supabase.userId, { timezone: Supabase.systemTimeZone() }, () => { busy = false; finish() })
            })
        } else {
            busy = true
            Supabase.signIn(email, passwordField.text, (err) => {
                busy = false
                if (err) error = err
                else finish()
            })
        }
    }

    // Dev/screenshot hook: fill the form and submit it like a user would.
    function signInWith(email, password) {
        if (mode !== "login") mode = "login"
        emailField.text = email
        passwordField.text = password
        submit()
    }

    // ---- view -----------------------------------------------------------
    LedgerScroll {
        id: backdrop
        anchors.fill: parent
        exiting: root.exiting
    }

    // Splash
    Item {
        anchors.fill: parent
        visible: root.stage === "splash"

        Column {
            anchors.centerIn: parent
            spacing: 8
            CyclingText {
                id: splashTitle
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Papa's Ledger"
                totalMs: root.leavingSplash ? root.titleExitMs : root.titleMs
                staggerMs: root.leavingSplash ? 60 : 70
                font.family: Theme.fontFamilyTitle
                font.pixelSize: 48
                color: Theme.foreground
            }
            CyclingText {
                id: splashSubtitle
                anchors.horizontalCenter: parent.horizontalCenter
                text: "The checkbook, reimagined."
                totalMs: root.leavingSplash ? root.subtitleExitMs : root.subtitleMs
                staggerMs: root.leavingSplash ? 20 : 25
                charWidthEm: 0.95
                font.family: Theme.fontFamilySans
                font.pixelSize: 18
                font.letterSpacing: 0.45
                color: Theme.foregroundMuted
            }
        }

        AppButton {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            text: Supabase.ready ? "Begin" : ""
            loading: !Supabase.ready
            iconName: Supabase.ready ? "" : "circle"
            variant: "filled"; tone: "blue"
            opacity: root.beginShown ? 1 : 0
            visible: opacity > 0
            enabled: root.beginShown && Supabase.ready
            Behavior on opacity { NumberAnimation { duration: root.beginShown ? 500 : root.exitButtonMs } }
            onClicked: root.begin()
        }

        Keys.onReturnPressed: root.begin()
        Keys.onEnterPressed: root.begin()
        focus: root.stage === "splash"
    }

    // Sign in / register
    FrostedCard {
        id: card
        visible: root.stage === "auth"
        backdrop: backdrop
        width: Math.min(448, root.width - 32)
        height: 560
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        opacity: root.cardShown && !root.exiting ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.exiting ? root.backgroundExitMs : root.cardFadeMs } }

        ColumnLayout {
            anchors.fill: parent
            spacing: 16

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Papa's Ledger"
                color: Theme.foreground
                font.family: Theme.fontFamilyTitle
                font.pixelSize: 48
            }
            CyclingText {
                id: authSubtitle
                Layout.alignment: Qt.AlignHCenter
                visible: root.contentShown
                text: root.mode === "login" ? "Login" : "Register"
                totalMs: root.switching ? root.authSubtitleExitMs : root.authSubtitleMs
                staggerMs: root.switching ? 20 : 25
                charWidthEm: 0.95
                font.family: Theme.fontFamilySans
                font.pixelSize: 18
                font.letterSpacing: 0.45
                color: Theme.foregroundMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12
                visible: root.contentShown
                opacity: root.formShown ? 1 : 0
                enabled: root.formShown
                Behavior on opacity { NumberAnimation { duration: root.formFadeMs } }

                Item { Layout.fillHeight: true }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    visible: root.mode === "register"
                    UnderlineField { id: firstField; label: "First Name"; Layout.fillWidth: true; onAccepted: lastField.forceActiveFocus() }
                    UnderlineField { id: lastField; label: "Last Name"; Layout.fillWidth: true; onAccepted: emailField.forceActiveFocus() }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    UnderlineField { id: emailField; label: "email"; Layout.fillWidth: true
                                     inputMethodHints: Qt.ImhEmailCharactersOnly; onAccepted: passwordField.forceActiveFocus() }
                    UnderlineField { id: passwordField; label: "password"; Layout.fillWidth: true; echoMode: TextInput.Password
                                     onAccepted: root.mode === "register" ? confirmField.forceActiveFocus() : root.submit() }
                    UnderlineField { id: confirmField; label: "confirm password"; Layout.fillWidth: true; echoMode: TextInput.Password
                                     visible: root.mode === "register"; onAccepted: root.submit() }
                    Text {
                        visible: root.error !== "" || root.info !== ""
                        text: root.error || root.info
                        color: root.error ? Theme.red : Theme.green
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                        Layout.leftMargin: 20; Layout.rightMargin: 20
                        font.family: Theme.fontFamilySans
                        font.pixelSize: Theme.textSm + 1
                    }
                    AppButton {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 8
                        text: root.mode === "login" ? "Login" : "Register"
                        variant: "filled"; tone: "blue"
                        loading: root.busy
                        onClicked: root.submit()
                    }
                }
                Item { Layout.fillHeight: true }
                AppButton {
                    Layout.alignment: Qt.AlignHCenter
                    variant: "ghost"; tone: "blue"
                    text: root.mode === "login" ? "Need an account? Register" : "Already have an account? Sign in"
                    onClicked: root.toggleMode()
                }
            }
        }
    }

    Component.onCompleted: {
        if (startStage === "auth") { showAuth(); return }
        splashTitle.play(false)
        later(titleMs, () => splashSubtitle.play(false))
        later(titleMs + subtitleMs + buttonDelayMs, () => beginShown = true)
    }
}
