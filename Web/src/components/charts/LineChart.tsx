import { useMemo, useState } from "react"
import { colors, chart } from "../../theme/tokens.ts"
import { labelStride, niceTicks, useSize } from "./chartUtils.ts"
import ChartTooltip from "./Tooltip.tsx"

export interface LineSeries {
    id: string
    label: string
    color: string
    values: (number | null)[]   // aligned with `labels`
}

interface LineChartProps {
    labels: string[]             // x-axis label per point
    tooltipTitles?: string[]     // fuller title per point (defaults to label)
    series: LineSeries[]
    area?: boolean               // gradient fill under the first series
    height?: number
    format: (n: number) => string
    formatAxis: (n: number) => string
    zeroLine?: boolean
}

const PAD = { top: 10, right: 12, bottom: 24, left: 52 }

// Balance-over-time chart: 2px lines, optional gradient area (as in the demo's
// Revenue Analytics card), crosshair + tooltip on hover.
function LineChart({ labels, tooltipTitles, series, area, height = 220, format, formatAxis, zeroLine = true }: LineChartProps) {
    const [ref, { width }] = useSize<HTMLDivElement>()
    const [hover, setHover] = useState<number | null>(null)
    const n = labels.length

    const { ticks, y, x } = useMemo(() => {
        const vals = series.flatMap((s) => s.values.filter((v): v is number => v != null))
        const lo = Math.min(0, ...vals), hi = Math.max(0, ...vals)
        const ticks = niceTicks(lo, hi, 4)
        const t0 = ticks[0], t1 = ticks[ticks.length - 1]
        const ih = height - PAD.top - PAD.bottom
        const iw = Math.max(1, width - PAD.left - PAD.right)
        return {
            ticks,
            y: (v: number) => PAD.top + ih - ((v - t0) / (t1 - t0 || 1)) * ih,
            x: (i: number) => PAD.left + (n <= 1 ? iw / 2 : (i / (n - 1)) * iw),
        }
    }, [series, width, height, n])

    const paths = series.map((s) => {
        let d = ""
        let pen = false
        s.values.forEach((v, i) => {
            if (v == null) { pen = false; return }
            d += `${pen ? "L" : "M"}${x(i).toFixed(1)},${y(v).toFixed(1)}`
            pen = true
        })
        return d
    })
    const first = series[0]
    const firstIdx = first ? first.values.findIndex((v) => v != null) : -1
    const areaPath = area && first && firstIdx >= 0
        ? `${paths[0]}L${x(n - 1).toFixed(1)},${y(Math.max(0, ticks[0]))}L${x(firstIdx).toFixed(1)},${y(Math.max(0, ticks[0]))}Z`
        : null
    const stride = labelStride(n, width - PAD.left)
    const gid = `area-${first?.id ?? "x"}`

    function onMove(e: React.MouseEvent<SVGSVGElement>) {
        const r = e.currentTarget.getBoundingClientRect()
        const px = e.clientX - r.left
        const iw = width - PAD.left - PAD.right
        const i = Math.round(((px - PAD.left) / (iw || 1)) * (n - 1))
        setHover(i >= 0 && i < n ? i : null)
    }

    return (
        <div ref={ref} className="relative w-full" style={{ height }}>
            {width > 0 && (
                <svg width={width} height={height} onMouseMove={onMove} onMouseLeave={() => setHover(null)} role="img">
                    <defs>
                        <linearGradient id={gid} x1="0" x2="0" y1="0" y2="1">
                            <stop offset="0%" stopColor={first?.color} stopOpacity={0.35} />
                            <stop offset="100%" stopColor={first?.color} stopOpacity={0} />
                        </linearGradient>
                    </defs>
                    {ticks.map((t) => (
                        <g key={t}>
                            <line x1={PAD.left} x2={width - PAD.right} y1={y(t)} y2={y(t)}
                                stroke={t === 0 && zeroLine ? colors.borderStrong : chart.grid} strokeDasharray={t === 0 ? undefined : "3 4"} />
                            <text x={PAD.left - 8} y={y(t)} dy="0.32em" textAnchor="end" fontSize={10} fill={chart.axis} className="tabular">{formatAxis(t)}</text>
                        </g>
                    ))}
                    {labels.map((l, i) => i % stride === 0 && (
                        <text key={i} x={x(i)} y={height - 6} textAnchor="middle" fontSize={10} fill={chart.axis}>{l}</text>
                    ))}
                    {areaPath && <path d={areaPath} fill={`url(#${gid})`} />}
                    {series.map((s, si) => (
                        <path key={s.id} d={paths[si]} fill="none" stroke={s.color} strokeWidth={2} strokeLinejoin="round" strokeLinecap="round" />
                    ))}
                    {hover != null && (
                        <g>
                            <line x1={x(hover)} x2={x(hover)} y1={PAD.top} y2={height - PAD.bottom} stroke={colors.borderStrong} />
                            {series.map((s) => s.values[hover] != null && (
                                <circle key={s.id} cx={x(hover)} cy={y(s.values[hover]!)} r={4.5} fill={s.color} stroke={colors.card} strokeWidth={2} />
                            ))}
                        </g>
                    )}
                </svg>
            )}
            {hover != null && (
                <ChartTooltip x={x(hover)} y={PAD.top} containerWidth={width}
                    title={tooltipTitles?.[hover] ?? labels[hover]}
                    rows={series.filter((s) => s.values[hover] != null).map((s) => ({ color: s.color, label: s.label, value: format(s.values[hover]!) }))} />
            )}
        </div>
    )
}

export default LineChart
