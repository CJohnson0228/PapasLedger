import { useState, type ReactNode } from "react"
import { colors } from "../../theme/tokens.ts"

export interface DonutSlice { id: string; label: string; value: number; color: string }

interface DonutChartProps {
    slices: DonutSlice[]
    size?: number
    thickness?: number
    center?: ReactNode
    format: (n: number) => string
    activeId?: string | null
    onHover?: (id: string | null) => void
}

// Spending by category. Slices are separated by a 2px surface gap; the legend
// beside it (rendered by the caller) carries names + amounts so identity is
// never color-alone.
function DonutChart({ slices, size = 180, thickness = 22, center, format, activeId, onHover }: DonutChartProps) {
    const [hoverLocal, setHoverLocal] = useState<string | null>(null)
    const hover = activeId !== undefined ? activeId : hoverLocal
    const setHover = (id: string | null) => { setHoverLocal(id); onHover?.(id) }
    const total = slices.reduce((s, x) => s + x.value, 0)
    const r = size / 2 - 4
    const c = size / 2
    let angle = -Math.PI / 2

    const arcs = total > 0 ? slices.map((s) => {
        const sweep = (s.value / total) * Math.PI * 2
        const a0 = angle, a1 = angle + sweep
        angle = a1
        const large = sweep > Math.PI ? 1 : 0
        const ri = r - thickness
        const p = (rad: number, a: number) => `${(c + rad * Math.cos(a)).toFixed(2)},${(c + rad * Math.sin(a)).toFixed(2)}`
        const d = sweep >= Math.PI * 2 - 1e-6
            ? `M${p(r, 0)}A${r},${r} 0 1 1 ${p(r, Math.PI)}A${r},${r} 0 1 1 ${p(r, 0)}M${p(ri, 0)}A${ri},${ri} 0 1 0 ${p(ri, Math.PI)}A${ri},${ri} 0 1 0 ${p(ri, 0)}Z`
            : `M${p(r, a0)}A${r},${r} 0 ${large} 1 ${p(r, a1)}L${p(ri, a1)}A${ri},${ri} 0 ${large} 0 ${p(ri, a0)}Z`
        return { ...s, d }
    }) : []
    const hovered = slices.find((s) => s.id === hover)

    return (
        <div className="relative shrink-0" style={{ width: size, height: size }}>
            <svg width={size} height={size} role="img" onMouseLeave={() => setHover(null)}>
                {total === 0 && <circle cx={c} cy={c} r={r - thickness / 2} fill="none" stroke={colors.elevated} strokeWidth={thickness} />}
                {arcs.map((a) => (
                    <path key={a.id} d={a.d} fill={a.color} stroke={colors.card} strokeWidth={2} fillRule="evenodd"
                        opacity={hover && hover !== a.id ? 0.35 : 1}
                        className="transition-opacity cursor-pointer"
                        onMouseEnter={() => setHover(a.id)} />
                ))}
            </svg>
            <div className="absolute inset-0 grid place-items-center pointer-events-none text-center">
                {hovered ? (
                    <div>
                        <div className="text-[11px] text-foreground-muted max-w-24 truncate">{hovered.label}</div>
                        <div className="text-base font-semibold tabular">{format(hovered.value)}</div>
                        <div className="text-[11px] text-foreground-subtle tabular">{((hovered.value / total) * 100).toFixed(0)}%</div>
                    </div>
                ) : center}
            </div>
        </div>
    )
}

export default DonutChart
