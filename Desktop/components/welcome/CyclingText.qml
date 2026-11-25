import QtQuick
import MainApp

// Gas-pump / slot-machine reveal (Web: components/global/CyclingText.tsx).
// play(): each character spins through random letters and lands on its real
// one, left to right in a ripple. play(true) runs it in reverse, spinning the
// text away to blank. Nothing shows until the first play().
Row {
    id: root
    property string text
    property int totalMs: 3000      // first char starting -> last char landing
    property int staggerMs: 70      // added per character, for the ripple
    property int tickMs: 50         // how fast a spinning character flips
    property real charWidthEm: 0.7  // fixed box per char so the width doesn't jitter
    property font font
    property color color: Theme.foreground

    signal finished()

    readonly property string alphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz1234567890"
    property var shown: []
    property bool reverse: false
    property double startedAt: 0

    function cyclable(c) { return /[a-zA-Z0-9]/.test(c) }
    function randomLetter() { return alphabet[Math.floor(Math.random() * alphabet.length)] }

    function play(rev) {
        reverse = !!rev
        shown = text.split("").map(c => reverse ? c : (cyclable(c) ? randomLetter() : c))
        startedAt = Date.now()
        ticker.restart()
    }
    // Jump straight to the landed state (no animation).
    function show() { ticker.stop(); reverse = false; shown = text.split("") }
    function clear() { ticker.stop(); shown = [] }

    Timer {
        id: ticker
        interval: root.tickMs
        repeat: true
        onTriggered: {
            const elapsed = Date.now() - root.startedAt
            const chars = root.text.split("")
            const cycleMs = Math.max(0, root.totalMs - (chars.length - 1) * root.staggerMs)
            let done = true
            root.shown = chars.map((c, i) => {
                const start = i * root.staggerMs
                const target = root.reverse ? "" : c
                if (elapsed >= start + cycleMs) return target
                done = false
                if (!root.cyclable(c)) return root.shown[i]
                return elapsed >= start ? root.randomLetter() : root.shown[i]
            })
            if (done) { stop(); root.finished() }
        }
    }

    Repeater {
        model: root.text.length
        Text {
            required property int index
            width: root.font.pixelSize * root.charWidthEm
            horizontalAlignment: Text.AlignHCenter
            text: root.shown[index] ?? ""
            color: root.color
            font: root.font
        }
    }
    // Keep the line height reserved even while blank.
    Text { width: 0; text: " "; font: root.font }
}
