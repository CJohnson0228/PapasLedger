import { clsx } from "clsx"

// Budget bar: category color while healthy, orange from 85%, red when over.
function ProgressBar({ pct, color, className }: { pct: number; color?: string; className?: string }) {
    const clamped = Math.max(0, Math.min(pct, 100))
    const state = pct > 100 ? "bg-red" : pct >= 85 ? "bg-orange" : ""
    return (
        <div className={clsx("h-2 rounded-full bg-elevated overflow-hidden", className)}>
            <div className={clsx("h-full rounded-full transition-[width] duration-500", state)}
                style={{ width: `${clamped}%`, backgroundColor: state ? undefined : color ?? "var(--color-blue)" }} />
        </div>
    )
}

export default ProgressBar
