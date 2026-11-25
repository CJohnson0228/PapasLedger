import { useState } from "react"
import { clsx } from "clsx"
import BalanceCard from "../../components/insights/BalanceCard.tsx"
import CashflowCard from "../../components/insights/CashflowCard.tsx"
import CategoryCard from "../../components/insights/CategoryCard.tsx"
import BudgetCard from "../../components/insights/BudgetCard.tsx"
import { useAccounts } from "../../lib/api.ts"

// Same insight cards as the dashboard, larger, with an account filter in one
// row above the charts.
function Reports() {
    const { data: accounts } = useAccounts()
    const [selected, setSelected] = useState<string[]>([])
    const ids = selected.length ? selected : null
    const toggle = (id: string) => setSelected((s) => (s.includes(id) ? s.filter((x) => x !== id) : [...s, id]))

    return (
        <div className="flex flex-col gap-4">
            <div className="flex items-center gap-2 flex-wrap">
                <span className="text-xs text-foreground-subtle mr-1">Accounts</span>
                <button onClick={() => setSelected([])}
                    className={clsx("h-8 px-3 rounded-full text-xs font-medium border cursor-pointer transition-colors",
                        !ids ? "bg-active border-border-strong text-foreground" : "border-border text-foreground-muted hover:text-foreground")}>
                    All
                </button>
                {accounts?.map((a) => (
                    <button key={a.id} onClick={() => toggle(a.id)}
                        className={clsx("h-8 px-3 rounded-full text-xs font-medium border cursor-pointer transition-colors flex items-center gap-1.5",
                            selected.includes(a.id) ? "bg-active border-border-strong text-foreground" : "border-border text-foreground-muted hover:text-foreground")}>
                        <span className="size-2 rounded-full" style={{ backgroundColor: a.color ?? undefined }} />{a.name}
                    </button>
                ))}
            </div>
            <div className="grid gap-4 xl:grid-cols-2">
                <BalanceCard key={`b${ids}`} accountIds={ids} />
                <CashflowCard accountIds={ids} />
                <CategoryCard accountIds={ids} />
                {/* Budgets are either household-wide or per single account. */}
                <BudgetCard accountId={ids?.length === 1 ? ids[0] : null} />
            </div>
        </div>
    )
}

export default Reports
