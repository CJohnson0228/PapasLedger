export function Legend({ items }: { items: { label: string; color: string; dashed?: boolean }[] }) {
    return (
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] text-foreground-muted">
            {items.map((i) => (
                <span key={i.label} className="flex items-center gap-1.5">
                    <span className="h-2 w-2 rounded-[2px]" style={{ backgroundColor: i.color }} />{i.label}
                </span>
            ))}
        </div>
    )
}
