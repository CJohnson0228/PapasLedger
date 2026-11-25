import type { ReactNode } from "react"

export interface TooltipRow { color: string; label: string; value: string }

// Floating readout used by every chart. Text stays in text tokens; the color
// swatch carries series identity.
function ChartTooltip({ x, y, title, rows, containerWidth }: {
    x: number; y: number; title: ReactNode; rows: TooltipRow[]; containerWidth: number
}) {
    const flip = x > containerWidth - 180
    return (
        <div className="pointer-events-none absolute z-10 min-w-36 rounded-md border border-border-strong bg-elevated/95 backdrop-blur px-3 py-2 shadow-xl shadow-black/50 text-xs"
            style={{ left: flip ? undefined : x + 14, right: flip ? containerWidth - x + 14 : undefined, top: Math.max(0, y - 10) }}>
            <div className="mb-1 text-foreground-muted">{title}</div>
            {rows.map((r) => (
                <div key={r.label} className="flex items-center justify-between gap-4 py-0.5">
                    <span className="flex items-center gap-1.5 text-foreground-muted">
                        <span className="size-2 rounded-full" style={{ backgroundColor: r.color }} />{r.label}
                    </span>
                    <span className="tabular font-medium text-foreground">{r.value}</span>
                </div>
            ))}
        </div>
    )
}

export default ChartTooltip
