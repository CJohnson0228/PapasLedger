import { useMemo, useState } from "react"
import { clsx } from "clsx"
import Panel from "../ui/Panel.tsx"
import Icon from "../ui/Icon.tsx"
import DonutChart, { type DonutSlice } from "../charts/DonutChart.tsx"
import Empty from "../ui/Empty.tsx"
import { useCategoryTotals } from "../../lib/api.ts"
import { addMonths, formatMonthLong, money, monthEnd, monthStart, today } from "../../lib/format.ts"
import { chart } from "../../theme/tokens.ts"

const MAX_SLICES = 7  // the rest fold into "Other" — never cycle colors

// Spending by category for one month, with month stepper.
function CategoryCard({ accountIds, className }: { accountIds: string[] | null; className?: string }) {
    const [month, setMonth] = useState(monthStart(today()))
    const [hover, setHover] = useState<string | null>(null)
    const { data } = useCategoryTotals(month, monthEnd(month), accountIds)

    const { slices, total } = useMemo(() => {
        const spent = (data ?? []).filter((r) => r.spent > 0).sort((a, b) => b.spent - a.spent)
        const head = spent.length > MAX_SLICES + 1 ? spent.slice(0, MAX_SLICES) : spent
        const tail = spent.slice(head.length)
        const slices: (DonutSlice & { icon: string })[] = head.map((r) => ({
            id: r.category_id ?? "none", label: r.name, value: r.spent, color: r.color, icon: r.icon,
        }))
        if (tail.length) slices.push({ id: "other", label: `Other (${tail.length})`, value: tail.reduce((s, r) => s + r.spent, 0), color: chart.other, icon: "ellipsis" })
        return { slices, total: spent.reduce((s, r) => s + r.spent, 0) }
    }, [data])

    const isCurrent = month === monthStart(today())
    return (
        <Panel title="Spending by category" icon="chart-pie" className={className}
            actions={
                <div className="flex items-center gap-1 text-xs text-foreground-muted">
                    <button className="p-1 rounded hover:bg-elevated cursor-pointer" onClick={() => setMonth(addMonths(month, -1))} aria-label="Previous month"><Icon name="chevron-left" size={14} /></button>
                    <span className="w-28 text-center">{formatMonthLong(month)}</span>
                    <button className="p-1 rounded hover:bg-elevated cursor-pointer disabled:opacity-30" disabled={isCurrent} onClick={() => setMonth(addMonths(month, 1))} aria-label="Next month"><Icon name="chevron-right" size={14} /></button>
                </div>}>
            {slices.length === 0 ? <Empty icon="chart-pie" title="No spending this month" /> : (
                <div className="flex items-center gap-5 flex-wrap justify-center">
                    <DonutChart slices={slices} format={money} activeId={hover} onHover={setHover}
                        center={<div><div className="text-[11px] text-foreground-muted">Spent</div><div className="text-base font-semibold tabular">{money(total)}</div></div>} />
                    <ul className="flex-1 min-w-48 space-y-1">
                        {slices.map((s) => (
                            <li key={s.id} onMouseEnter={() => setHover(s.id)} onMouseLeave={() => setHover(null)}
                                className={clsx("flex items-center gap-2 text-sm rounded px-1.5 py-1 transition-colors", hover === s.id && "bg-elevated")}>
                                <span className="size-2.5 rounded-[3px] shrink-0" style={{ backgroundColor: s.color }} />
                                <span className="flex-1 truncate text-foreground-muted">{s.label}</span>
                                <span className="tabular">{money(s.value)}</span>
                                <span className="w-10 text-right text-xs tabular text-foreground-subtle">{((s.value / total) * 100).toFixed(0)}%</span>
                            </li>
                        ))}
                    </ul>
                </div>
            )}
        </Panel>
    )
}

export default CategoryCard
