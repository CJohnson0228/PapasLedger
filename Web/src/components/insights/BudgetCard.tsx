import { useState } from "react"
import { Link } from "react-router"
import Panel from "../ui/Panel.tsx"
import Icon from "../ui/Icon.tsx"
import Gauge from "../charts/Gauge.tsx"
import ProgressBar from "../ui/ProgressBar.tsx"
import Empty from "../ui/Empty.tsx"
import { useBudgetStatus } from "../../lib/api.ts"
import { addMonths, formatMonthLong, money, monthStart, today } from "../../lib/format.ts"

// Budget vs actual for one month. accountId null = user-wide budgets.
function BudgetCard({ accountId, className, compact }: { accountId: string | null; className?: string; compact?: boolean }) {
    const [month, setMonth] = useState(monthStart(today()))
    const { data } = useBudgetStatus(month, accountId)
    const rows = data ?? []
    const budgeted = rows.reduce((s, r) => s + r.budgeted, 0)
    const spent = rows.reduce((s, r) => s + Math.min(r.spent, r.budgeted), 0)
    const over = rows.filter((r) => r.spent > r.budgeted)
    const leftPct = budgeted > 0 ? ((budgeted - spent) / budgeted) * 100 : 0
    const isCurrent = month === monthStart(today())

    return (
        <Panel title="Budget vs actual" icon="target" className={className}
            actions={
                <div className="flex items-center gap-1 text-xs text-foreground-muted">
                    <button className="p-1 rounded hover:bg-elevated cursor-pointer" onClick={() => setMonth(addMonths(month, -1))} aria-label="Previous month"><Icon name="chevron-left" size={14} /></button>
                    <span className="w-28 text-center">{formatMonthLong(month)}</span>
                    <button className="p-1 rounded hover:bg-elevated cursor-pointer disabled:opacity-30" disabled={isCurrent} onClick={() => setMonth(addMonths(month, 1))} aria-label="Next month"><Icon name="chevron-right" size={14} /></button>
                </div>}>
            {rows.length === 0 ? (
                <Empty icon="target" title="No budgets yet">
                    <Link to="/budgets" className="text-blue hover:underline">Set up monthly budgets</Link> to track spending by category.
                </Empty>
            ) : (
                <div className={compact ? "flex flex-col items-center" : "flex gap-5 flex-wrap items-start"}>
                    <div className="flex flex-col items-center mx-auto">
                        <Gauge value={leftPct} label={`${Math.round(leftPct)}%`} sublabel="of budget left" />
                        <div className="text-xs text-foreground-muted tabular -mt-1">
                            {money(budgeted - spent)} left of {money(budgeted)}
                        </div>
                        {over.length > 0 && (
                            <div className="mt-1 flex items-center gap-1 text-xs text-red">
                                <Icon name="circle-alert" size={12} />{over.length} over budget
                            </div>
                        )}
                    </div>
                    {!compact && (
                        <ul className="flex-1 min-w-56 space-y-3">
                            {rows.map((r) => (
                                <li key={r.budget_id}>
                                    <div className="flex items-center gap-2 text-sm mb-1">
                                        <Icon name={r.icon} size={14} className="shrink-0" />
                                        <span className="flex-1 truncate">{r.name}</span>
                                        <span className="tabular text-foreground-muted text-xs">
                                            <span className={r.spent > r.budgeted ? "text-red font-medium" : "text-foreground"}>{money(r.spent)}</span> / {money(r.budgeted)}
                                        </span>
                                    </div>
                                    <ProgressBar pct={r.pct ?? 0} color={r.color} />
                                </li>
                            ))}
                        </ul>
                    )}
                </div>
            )}
        </Panel>
    )
}

export default BudgetCard
