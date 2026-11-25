import QtQuick
import MainApp

// Spending-by-category donut (Web: DonutChart.tsx). slices: [{id, label, value, color}]
// `activeId` is shared with the legend list beside it.
Item {
    id: donut
    property var slices: []
    property string activeId: ""
    property real thickness: 22
    property string centerLabel: "Spent"
    readonly property real total: slices.reduce((s, x) => s + x.value, 0)
    readonly property var active: slices.find(s => s.id === activeId) || null

    implicitWidth: 180
    implicitHeight: 180

    onSlicesChanged: canvas.requestPaint()
    onActiveIdChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const c = width / 2, r = width / 2 - 4, ri = r - donut.thickness
            if (donut.total <= 0) {
                ctx.strokeStyle = Theme.elevated; ctx.lineWidth = donut.thickness
                ctx.beginPath(); ctx.arc(c, c, r - donut.thickness / 2, 0, Math.PI * 2); ctx.stroke(); return
            }
            let a = -Math.PI / 2
            for (const s of donut.slices) {
                const sweep = s.value / donut.total * Math.PI * 2
                ctx.globalAlpha = donut.activeId && donut.activeId !== s.id ? 0.35 : 1
                ctx.fillStyle = s.color
                ctx.beginPath(); ctx.arc(c, c, r, a, a + sweep); ctx.arc(c, c, ri, a + sweep, a, true); ctx.closePath(); ctx.fill()
                // 2px surface gap between slices
                ctx.globalAlpha = 1; ctx.strokeStyle = Theme.card; ctx.lineWidth = 2; ctx.stroke()
                a += sweep
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: (m) => {
            const c = width / 2, dx = m.x - c, dy = m.y - c, d = Math.sqrt(dx * dx + dy * dy)
            if (d > width / 2 - 4 || d < width / 2 - 4 - donut.thickness || donut.total <= 0) { donut.activeId = ""; return }
            let ang = Math.atan2(dy, dx) + Math.PI / 2; if (ang < 0) ang += Math.PI * 2
            let acc = 0
            for (const s of donut.slices) { acc += s.value / donut.total * Math.PI * 2; if (ang <= acc) { donut.activeId = s.id; return } }
        }
        onExited: donut.activeId = ""
    }

    Column {
        anchors.centerIn: parent
        Text { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 100); elide: Text.ElideRight
               text: donut.active ? donut.active.label : donut.centerLabel
               color: Theme.foregroundMuted; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
        Text { anchors.horizontalCenter: parent.horizontalCenter
               text: Fmt.money(donut.active ? donut.active.value : donut.total)
               color: Theme.foreground; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textLg; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
        Text { anchors.horizontalCenter: parent.horizontalCenter; visible: !!donut.active
               text: donut.active && donut.total ? Math.round(donut.active.value / donut.total * 100) + "%" : ""
               color: Theme.foregroundSubtle; font.family: Theme.fontFamilySans; font.pixelSize: Theme.textXs }
    }
}
