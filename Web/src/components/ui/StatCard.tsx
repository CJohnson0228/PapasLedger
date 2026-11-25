import { clsx } from "clsx"
import type { ReactNode } from "react"
import Icon from "./Icon.tsx"
import type { IconName } from "../../theme/icons.ts"

type Accent = "blue" | "green" | "yellow" | "red" | "purple" | "orange"

interface StatCardProps {
    label: string
    icon: IconName
    accent: Accent
    value: ReactNode
    delta?: { value: string; positive: boolean } | null
    footnote?: ReactNode
}

const ACCENT: Record<Accent, { text: string; glow: string }> = {
    blue:   { text: "text-blue",   glow: "from-blue/12" },
    green:  { text: "text-green",  glow: "from-green/12" },
    yellow: { text: "text-yellow", glow: "from-yellow/12" },
    red:    { text: "text-red",    glow: "from-red/12" },
    purple: { text: "text-purple", glow: "from-purple/12" },
    orange: { text: "text-orange", glow: "from-orange/12" },
}

// KPI tile from the demo: icon + label, big figure, small delta, footnote,
// with a faint accent glow in the corner.
function StatCard({ label, icon, accent, value, delta, footnote }: StatCardProps) {
    const a = ACCENT[accent]
    return (
        <div className="relative overflow-hidden bg-card border-subtle rounded-lg p-4 min-w-0">
            <div className={clsx("pointer-events-none absolute -right-10 -bottom-16 size-40 rounded-full bg-radial to-transparent to-70%", a.glow)} />
            <div className="flex items-center gap-2 text-sm text-foreground-muted">
                <span className={clsx("grid place-items-center size-6 rounded-md bg-elevated", a.text)}>
                    <Icon name={icon} size={14} />
                </span>
                {label}
            </div>
            <div className="mt-4 flex items-baseline gap-2 flex-wrap">
                <span className="text-2xl font-semibold tabular tracking-tight">{value}</span>
                {delta && (
                    <span className={clsx("flex items-center text-xs font-medium tabular", delta.positive ? "text-green" : "text-red")}>
                        <Icon name={delta.positive ? "arrow-up-right" : "arrow-down-right"} size={13} />
                        {delta.value}
                    </span>
                )}
            </div>
            {footnote && <div className="mt-1 text-[11px] uppercase tracking-wide text-foreground-subtle">{footnote}</div>}
        </div>
    )
}

export default StatCard
