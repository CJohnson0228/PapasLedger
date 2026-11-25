import QtQuick
import MainApp

// Budget health dial (Web: Gauge.tsx): share of the month's budget left.
// Status shown by color AND a word, never color alone.
Item {
    id: gauge
    property real value: 0          // 0..100 (% left)
    property string label: Math.round(value) + "%"
    property string sublabel: ""
    property real size: 168
    readonly property real v: Math.max(0, Math.min(100, value))
    // Healthy ≥40% left · Watch ≥15% · Tight >0% · Over = nothing left
    readonly property color statusColor: v >= 40 ? Theme.green : v >= 15 ? Theme.orange : Theme.red
    readonly property string statusText: v >= 40 ? "HEALTHY" : v >= 15 ? "WATCH" : v > 0 ? "TIGHT" : "OVER"

    implicitWidth: size
    implicitHeight: size * 0.82
    onValueChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        width: gauge.size; height: gauge.size * 0.82
        renderTarget: Canvas.FramebufferObject
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const r = gauge.size / 2 - 12, cx = gauge.size / 2, cy = gauge.size / 2
            const start = Math.PI * 0.8, sweepAll = Math.PI * 1.4, ticks = 36
            ctx.lineWidth = 3; ctx.lineCap = "round"
            for (let i = 0; i < ticks; ++i) {
                const a = start + sweepAll * i / (ticks - 1)
                const on = (i / (ticks - 1)) * 100 <= gauge.v && gauge.v > 0
                ctx.strokeStyle = on ? gauge.statusColor : Theme.elevated
                ctx.beginPath()
                ctx.moveTo(cx + (r - 10) * Math.cos(a), cy + (r - 10) * Math.sin(a))
                ctx.lineTo(cx + r * Math.cos(a), cy + r * Math.sin(a))
                ctx.stroke()
            }
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: gauge.size * 0.30
        spacing: 1
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: gauge.label; color: Theme.foreground
               font.family: Theme.fontFamilySans; font.pixelSize: 28; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: gauge.statusText; color: gauge.statusColor
               font.family: Theme.fontFamilySans; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; visible: gauge.sublabel !== ""; text: gauge.sublabel; color: Theme.foregroundSubtle
               font.family: Theme.fontFamilySans; font.pixelSize: 10 }
    }
}
