import { colors } from "../../theme/tokens.ts"

// Budget health gauge (the demo's "Financial Health" dial): fraction of the
// month's total budget still unspent. Status color + label, never color alone.
function Gauge({ value, label, sublabel, size = 168 }: { value: number; label: string; sublabel?: string; size?: number }) {
    const v = Math.max(0, Math.min(100, value))
    // Healthy ≥40% left · Watch ≥15% · Tight >0% · Over = nothing left
    const status = v >= 40 ? { c: colors.green, t: "Healthy" } : v >= 15 ? { c: colors.orange, t: "Watch" }
        : { c: colors.red, t: v > 0 ? "Tight" : "Over" }
    const r = size / 2 - 12
    const cx = size / 2, cy = size / 2
    const start = Math.PI * 0.8, sweepAll = Math.PI * 1.4
    const ticks = 36
    return (
        <div className="relative" style={{ width: size, height: size * 0.82 }}>
            <svg width={size} height={size * 0.82}>
                {Array.from({ length: ticks }, (_, i) => {
                    const a = start + (sweepAll * i) / (ticks - 1)
                    const on = (i / (ticks - 1)) * 100 <= v && v > 0
                    return (
                        <line key={i}
                            x1={cx + (r - 10) * Math.cos(a)} y1={cy + (r - 10) * Math.sin(a)}
                            x2={cx + r * Math.cos(a)} y2={cy + r * Math.sin(a)}
                            stroke={on ? status.c : colors.elevated} strokeWidth={3} strokeLinecap="round" />
                    )
                })}
            </svg>
            <div className="absolute inset-x-0 top-[34%] text-center">
                <div className="text-3xl font-semibold tabular">{label}</div>
                <div className="text-[11px] font-semibold uppercase tracking-wider" style={{ color: status.c }}>{status.t}</div>
                {sublabel && <div className="mt-0.5 text-[11px] text-foreground-subtle">{sublabel}</div>}
            </div>
        </div>
    )
}

export default Gauge
