import QtQuick
import MainApp

// Balance-over-time chart (Web: charts/LineChart.tsx).
//   labels: ["Jan", ...]            x-axis label per point
//   titles: ["January 2026", ...]   tooltip title per point (optional)
//   series: [{id, label, color, values: [number|null, ...]}]
Item {
    id: chart
    property var labels: []
    property var titles: []
    property var series: []
    property bool area: false
    property int hover: -1

    readonly property int padL: 52
    readonly property int padR: 12
    readonly property int padT: 10
    readonly property int padB: 24
    property var ticks: [0]

    implicitHeight: 220

    function recompute() {
        let lo = 0, hi = 0
        for (const s of series) for (const v of s.values) if (v !== null && v !== undefined) { lo = Math.min(lo, v); hi = Math.max(hi, v) }
        ticks = Fmt.niceTicks(lo, hi, 4)
        canvas.requestPaint()
    }
    function xAt(i) { const iw = width - padL - padR; const n = labels.length; return padL + (n <= 1 ? iw / 2 : i / (n - 1) * iw) }
    function yAt(v) { const t0 = ticks[0], t1 = ticks[ticks.length - 1]; const ih = height - padT - padB; return padT + ih - (v - t0) / ((t1 - t0) || 1) * ih }

    onSeriesChanged: recompute()
    onLabelsChanged: recompute()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onHoverChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const W = width, H = height, n = chart.labels.length
            ctx.font = "10px '" + Theme.fontFamilySans + "'"
            // grid + y labels
            ctx.textAlign = "right"; ctx.textBaseline = "middle"
            for (const t of chart.ticks) {
                const y = Math.round(chart.yAt(t)) + 0.5
                ctx.strokeStyle = t === 0 ? Theme.borderStrong : Theme.chartGrid
                ctx.setLineDash(t === 0 ? [] : [3, 4])
                ctx.beginPath(); ctx.moveTo(chart.padL, y); ctx.lineTo(W - chart.padR, y); ctx.stroke()
                ctx.fillStyle = Theme.chartAxis
                ctx.fillText(Fmt.moneyCompact(t), chart.padL - 8, y)
            }
            ctx.setLineDash([])
            // x labels (stride so they never collide)
            ctx.textAlign = "center"; ctx.textBaseline = "alphabetic"
            const stride = Math.max(1, Math.ceil(n / Math.max(1, Math.floor((W - chart.padL) / 56))))
            for (let i = 0; i < n; i += stride) { ctx.fillStyle = Theme.chartAxis; ctx.fillText(chart.labels[i], chart.xAt(i), H - 6) }
            // area under first series
            if (chart.area && chart.series.length > 0) {
                const s = chart.series[0]
                const first = s.values.findIndex(v => v !== null && v !== undefined)
                if (first >= 0) {
                    const base = chart.yAt(Math.max(0, chart.ticks[0]))
                    const g = ctx.createLinearGradient(0, chart.padT, 0, H - chart.padB)
                    g.addColorStop(0, Theme.alpha(s.color, 0.35)); g.addColorStop(1, Theme.alpha(s.color, 0))
                    ctx.fillStyle = g
                    ctx.beginPath(); ctx.moveTo(chart.xAt(first), base)
                    for (let i = first; i < n; ++i) if (s.values[i] !== null) ctx.lineTo(chart.xAt(i), chart.yAt(s.values[i]))
                    ctx.lineTo(chart.xAt(n - 1), base); ctx.closePath(); ctx.fill()
                }
            }
            // lines (2px)
            ctx.lineWidth = 2; ctx.lineJoin = "round"; ctx.lineCap = "round"
            for (const s of chart.series) {
                ctx.strokeStyle = s.color; ctx.beginPath()
                let pen = false
                for (let i = 0; i < n; ++i) {
                    const v = s.values[i]
                    if (v === null || v === undefined) { pen = false; continue }
                    if (pen) ctx.lineTo(chart.xAt(i), chart.yAt(v)); else ctx.moveTo(chart.xAt(i), chart.yAt(v))
                    pen = true
                }
                ctx.stroke()
            }
            // crosshair + markers
            if (chart.hover >= 0) {
                const x = Math.round(chart.xAt(chart.hover)) + 0.5
                ctx.lineWidth = 1; ctx.strokeStyle = Theme.borderStrong
                ctx.beginPath(); ctx.moveTo(x, chart.padT); ctx.lineTo(x, H - chart.padB); ctx.stroke()
                for (const s of chart.series) {
                    const v = s.values[chart.hover]
                    if (v === null || v === undefined) continue
                    ctx.beginPath(); ctx.arc(x, chart.yAt(v), 4.5, 0, Math.PI * 2)
                    ctx.fillStyle = s.color; ctx.fill(); ctx.lineWidth = 2; ctx.strokeStyle = Theme.card; ctx.stroke()
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: (m) => {
            const n = chart.labels.length, iw = chart.width - chart.padL - chart.padR
            const i = Math.round((m.x - chart.padL) / (iw || 1) * (n - 1))
            chart.hover = i >= 0 && i < n ? i : -1
        }
        onExited: chart.hover = -1
    }

    ChartTooltip {
        visible: chart.hover >= 0
        anchorX: chart.hover >= 0 ? chart.xAt(chart.hover) : 0
        containerWidth: chart.width
        title: chart.hover >= 0 ? (chart.titles[chart.hover] || chart.labels[chart.hover]) : ""
        rows: chart.hover < 0 ? [] : chart.series.filter(s => s.values[chart.hover] !== null && s.values[chart.hover] !== undefined)
            .map(s => ({ color: s.color, label: s.label, value: Fmt.money(s.values[chart.hover]) }))
    }
}
