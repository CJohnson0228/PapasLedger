import { useMemo, useState } from "react"
import { chart, colors } from "../../theme/tokens.ts"
import { labelStride, niceTicks, useSize } from "./chartUtils.ts"
import ChartTooltip from "./Tooltip.tsx"

interface CashflowChartProps {
    labels: string[]
    tooltipTitles?: string[]
    inflow: number[]
    outflow: number[]   // positive numbers; drawn below zero like the demo
    height?: number
    format: (n: number) => string
    formatAxis: (n: number) => string
}

const PAD = { top: 10, right: 8, bottom: 24, left: 52 }
const R = 4

// Rounded bar anchored to the zero line: only the data end is rounded.
function bar(x: number, w: number, y0: number, y1: number) {
    const up = y1 < y0
    const h = Math.abs(y1 - y0)
    const r = Math.min(R, h, w / 2)
    if (h < 0.5) return ""
    return up
        ? `M${x},${y0}V${y1 + r}Q${x},${y1} ${x + r},${y1}H${x + w - r}Q${x + w},${y1} ${x + w},${y1 + r}V${y0}Z`
        : `M${x},${y0}V${y1 - r}Q${x},${y1} ${x + r},${y1}H${x + w - r}Q${x + w},${y1} ${x + w},${y1 - r}V${y0}Z`
}

// Income vs spending: inflow up, outflow down from a shared zero line.
function CashflowChart({ labels, tooltipTitles, inflow, outflow, height = 220, format, formatAxis }: CashflowChartProps) {
    const [ref, { width }] = useSize<HTMLDivElement>()
    const [hover, setHover] = useState<number | null>(null)
    const n = labels.length

    const { ticks, y, slot } = useMemo(() => {
        const hi = Math.max(1, ...inflow)
        const lo = -Math.max(0, ...outflow)
        const ticks = niceTicks(lo, hi, 4)
        const t0 = ticks[0], t1 = ticks[ticks.length - 1]
        const ih = height - PAD.top - PAD.bottom
        return {
            ticks,
            y: (v: number) => PAD.top + ih - ((v - t0) / (t1 - t0 || 1)) * ih,
            slot: Math.max(1, (width - PAD.left - PAD.right) / Math.max(1, n)),
        }
    }, [inflow, outflow, width, height, n])

    const bw = Math.max(3, Math.min(28, slot * 0.55))
    const stride = labelStride(n, width - PAD.left)
    const cx = (i: number) => PAD.left + slot * i + slot / 2

    return (
        <div ref={ref} className="relative w-full" style={{ height }}>
            {width > 0 && (
                <svg width={width} height={height} role="img" onMouseLeave={() => setHover(null)}>
                    {ticks.map((t) => (
                        <g key={t}>
                            <line x1={PAD.left} x2={width - PAD.right} y1={y(t)} y2={y(t)}
                                stroke={t === 0 ? colors.borderStrong : chart.grid} strokeDasharray={t === 0 ? undefined : "3 4"} />
                            <text x={PAD.left - 8} y={y(t)} dy="0.32em" textAnchor="end" fontSize={10} fill={chart.axis} className="tabular">{formatAxis(t)}</text>
                        </g>
                    ))}
                    {labels.map((l, i) => (
                        <g key={i} onMouseEnter={() => setHover(i)}>
                            <rect x={cx(i) - slot / 2} y={PAD.top} width={slot} height={height - PAD.top - PAD.bottom}
                                fill={hover === i ? colors.elevated : "transparent"} rx={6} />
                            {/* 2px surface gap between the two bars via the stroke */}
                            <path d={bar(cx(i) - bw / 2, bw, y(0) - 1, y(inflow[i]))} fill={chart.inflow} stroke={colors.card} strokeWidth={1} />
                            <path d={bar(cx(i) - bw / 2, bw, y(0) + 1, y(-outflow[i]))} fill={chart.outflow} stroke={colors.card} strokeWidth={1} />
                            {i % stride === 0 && (
                                <text x={cx(i)} y={height - 6} textAnchor="middle" fontSize={10} fill={chart.axis}>{l}</text>
                            )}
                        </g>
                    ))}
                </svg>
            )}
            {hover != null && (
                <ChartTooltip x={cx(hover)} y={PAD.top} containerWidth={width}
                    title={tooltipTitles?.[hover] ?? labels[hover]}
                    rows={[
                        { color: chart.inflow, label: "In", value: format(inflow[hover]) },
                        { color: chart.outflow, label: "Out", value: format(outflow[hover]) },
                        { color: "transparent", label: "Net", value: format(inflow[hover] - outflow[hover]) },
                    ]} />
            )}
        </div>
    )
}

export default CashflowChart
