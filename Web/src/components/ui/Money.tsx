import { clsx } from "clsx"
import { money } from "../../lib/format.ts"

interface MoneyProps {
    value: number | null | undefined
    colored?: boolean      // green/red by sign
    signed?: boolean       // show + for positives
    absolute?: boolean
    className?: string
}

function Money({ value, colored, signed, absolute, className }: MoneyProps) {
    const v = value ?? 0
    const shown = absolute ? Math.abs(v) : v
    return (
        <span className={clsx("tabular", colored && (v < 0 ? "text-red" : v > 0 ? "text-green" : "text-foreground-muted"), className)}>
            {signed && v > 0 ? "+" : ""}{money(shown)}
        </span>
    )
}

export default Money
