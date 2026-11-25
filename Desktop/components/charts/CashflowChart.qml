import QtQuick
import MainApp

// Income (up) vs spending (down) from a shared zero line (Web: CashflowChart.tsx).
Item {
    id: chart
    property var labels: []
    property var titles: []
    property var inflow: []
    property var outflow: []   // positive numbers
    property int hover: -1
    readonly property int padL: 52
    readonly property int padR: 8
    readonly property int padT: 10
    readonly property int padB: 24
    property var ticks: [0]
    readonly property real slot: Math.max(1, (width - padL - padR) / Math.max(1, labels.length))
    readonly property real barW: Math.max(3, Math.min(28, slot * 0.55))

    implicitHeight: 220

    function recompute() {
        let hi = 1, lo = 0
        for (const v of inflow) hi = Math.max(hi, v)
        for (const v of outflow) lo = Math.min(lo, -v)
        ticks = Fmt.niceTicks(lo, hi, 4)
        canvas.requestPaint()
    }
    function yAt(v) { const t0 = ticks[0], t1 = ticks[ticks.length - 1]; const ih = height - padT - padB; return padT + ih - (v - t0) / ((t1 - t0) || 1) * ih }
    function cx(i) { return padL + slot * i + slot / 2 }

    onInflowChanged: recompute()
    onOutflowChanged: recompute()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onHoverChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject
        function bar(ctx, x, w, y0, y1) {
            const up = y1 < y0, h = Math.abs(y1 - y0), r = Math.min(4, h, w / 2)
            if (h < 0.5) return
            ctx.beginPath()
            ctx.moveTo(x, y0)
            if (up) { ctx.lineTo(x, y1 + r); ctx.quadraticCurveTo(x, y1, x + r, y1); ctx.lineTo(x + w - r, y1); ctx.quadraticCurveTo(x + w, y1, x + w, y1 + r); ctx.lineTo(x + w, y0) }
            else    { ctx.lineTo(x, y1 - r); ctx.quadraticCurveTo(x, y1, x + r, y1); ctx.lineTo(x + w - r, y1); ctx.quadraticCurveTo(x + w, y1, x + w, y1 - r); ctx.lineTo(x + w, y0) }
            ctx.closePath(); ctx.fill()
        }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const W = width, H = height, n = chart.labels.length
            ctx.font = "10px '" + Theme.fontFamilySans + "'"
            ctx.textAlign = "right"; ctx.textBaseline = "middle"
            for (const t of chart.ticks) {
                const y = Math.round(chart.yAt(t)) + 0.5
                ctx.strokeStyle = t === 0 ? Theme.borderStrong : Theme.chartGrid
                ctx.setLineDash(t === 0 ? [] : [3, 4])
                ctx.beginPath(); ctx.moveTo(chart.padL, y); ctx.lineTo(W - chart.padR, y); ctx.stroke()
                ctx.fillStyle = Theme.chartAxis; ctx.fillText(Fmt.moneyCompact(t), chart.padL - 8, y)
            }
            ctx.setLineDash([])
            const stride = Math.max(1, Math.ceil(n / Math.max(1, Math.floor((W - chart.padL) / 56))))
            const y0 = chart.yAt(0)
            for (let i = 0; i < n; ++i) {
                const x = chart.cx(i)
                if (i === chart.hover) {
                    ctx.fillStyle = Theme.elevated
                    ctx.fillRect(x - chart.slot / 2, chart.padT, chart.slot, H - chart.padT - chart.padB)
                }
                ctx.fillStyle = Theme.chartInflow
                bar(ctx, x - chart.barW / 2, chart.barW, y0 - 1, chart.yAt(chart.inflow[i] || 0))   // 2px gap at zero
                ctx.fillStyle = Theme.chartOutflow
                bar(ctx, x - chart.barW / 2, chart.barW, y0 + 1, chart.yAt(-(chart.outflow[i] || 0)))
                if (i % stride === 0) {
                    ctx.fillStyle = Theme.chartAxis; ctx.textAlign = "center"; ctx.textBaseline = "alphabetic"
                    ctx.fillText(chart.labels[i], x, H - 6)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: (m) => { const i = Math.floor((m.x - chart.padL) / chart.slot); chart.hover = i >= 0 && i < chart.labels.length ? i : -1 }
        onExited: chart.hover = -1
    }

    ChartTooltip {
        visible: chart.hover >= 0
        anchorX: chart.hover >= 0 ? chart.cx(chart.hover) : 0
        containerWidth: chart.width
        title: chart.hover >= 0 ? (chart.titles[chart.hover] || chart.labels[chart.hover]) : ""
        rows: chart.hover < 0 ? [] : [
            { color: Theme.chartInflow, label: "In", value: Fmt.money(chart.inflow[chart.hover]) },
            { color: Theme.chartOutflow, label: "Out", value: Fmt.money(chart.outflow[chart.hover]) },
            { color: "transparent", label: "Net", value: Fmt.money(chart.inflow[chart.hover] - chart.outflow[chart.hover]) }]
    }
}
