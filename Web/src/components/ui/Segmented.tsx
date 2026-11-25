import { clsx } from "clsx"

interface SegmentedProps<T extends string> {
    value: T
    options: { value: T; label: string }[]
    onChange: (v: T) => void
    size?: "sm" | "md"
}

// The demo's "Monthly | Weekly | Yearly" pill switch.
function Segmented<T extends string>({ value, options, onChange, size = "sm" }: SegmentedProps<T>) {
    return (
        <div className="inline-flex p-0.5 rounded-md bg-elevated border border-border">
            {options.map((o) => (
                <button key={o.value} type="button" onClick={() => onChange(o.value)}
                    className={clsx(
                        "rounded-[5px] font-medium transition-colors cursor-pointer",
                        size === "sm" ? "px-2.5 h-6 text-[11px]" : "px-3.5 h-8 text-sm",
                        o.value === value ? "bg-active text-foreground shadow-sm ring-1 ring-border-strong" : "text-foreground-muted hover:text-foreground",
                    )}>
                    {o.label}
                </button>
            ))}
        </div>
    )
}

export default Segmented
