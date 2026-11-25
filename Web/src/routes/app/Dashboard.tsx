import { useState } from "react"
import { Link } from "react-router"
import StatCard from "../../components/ui/StatCard.tsx"
import Panel from "../../components/ui/Panel.tsx"
import Icon from "../../components/ui/Icon.tsx"
import Money from "../../components/ui/Money.tsx"
import Empty from "../../components/ui/Empty.tsx"
import Button from "../../components/global/Button.tsx"
import CategoryBadge from "../../components/ui/CategoryBadge.tsx"
import BalanceCard from "../../components/insights/BalanceCard.tsx"
import CashflowCard from "../../components/insights/CashflowCard.tsx"
import CategoryCard from "../../components/insights/CategoryCard.tsx"
import BudgetCard from "../../components/insights/BudgetCard.tsx"
import AccountModal from "../../components/ledger/AccountModal.tsx"
import { useAccounts, useBudgetStatus, useCashflow, useRecentTransactions } from "../../lib/api.ts"
import { addMonths, formatDate, formatMonthLong, money, monthStart, today } from "../../lib/format.ts"
import { displayName, useUser } from "../../state/session.ts"

function pctChange(now: number, before: number) {
    if (!before) return null
    const p = ((now - before) / Math.abs(before)) * 100
    return { value: `${Math.abs(p).toFixed(1)}%`, positive: p >= 0 }
}

// User-wide overview: everything across all accounts.
function Dashboard() {
    const user = useUser()
    const { data: accounts } = useAccounts()
    const [adding, setAdding] = useState(false)
    const thisMonth = monthStart(today())
    const lastMonth = addMonths(thisMonth, -1)
    const { data: cash } = useCashflow(lastMonth, today(), "month", null)
    const { data: budgets } = useBudgetStatus(thisMonth, null)
    const { data: recent } = useRecentTransactions(7)

    if (accounts && accounts.length === 0) {
        return (
            <div className="max-w-lg mx-auto mt-16 bg-card border-subtle rounded-xl p-8">
                <Empty icon="wallet" title={`Welcome, ${displayName(user)}!`}>
                    Start by adding an account, or bring in everything from the old Papa’s Ledger app.
                </Empty>
                <div className="flex justify-center gap-2">
                    <Button label="Add an account" icon="plus" variant="filled" color="blue" onClick={() => setAdding(true)} />
                    <Link to="/import"><Button label="Import a backup" icon="upload" variant="outlined" /></Link>
                </div>
                <AccountModal open={adding} onClose={() => setAdding(false)} />
            </div>
        )
    }

    const now = cash?.find((c) => c.bucket === thisMonth)
    const prev = cash?.find((c) => c.bucket === lastMonth)
    const netWorth = (accounts ?? []).reduce((s, a) => s + (a.current_balance ?? 0), 0)
    const budgeted = (budgets ?? []).reduce((s, b) => s + b.budgeted, 0)
    const spentInBudget = (budgets ?? []).reduce((s, b) => s + b.spent, 0)
    const monthLabel = formatMonthLong(thisMonth).toUpperCase()

    return (
        <div className="flex flex-col gap-4">
            <p className="text-sm text-foreground-muted -mt-1">Good to see you, <span className="text-foreground">{displayName(user)}</span>. Here’s where everything stands.</p>
            <div className="grid gap-4 grid-cols-1 sm:grid-cols-2 xl:grid-cols-4">
                <StatCard label="Total balance" icon="wallet" accent="blue" value={money(netWorth)}
                    footnote={`${accounts?.length ?? 0} account${accounts?.length === 1 ? "" : "s"}`} />
                <StatCard label="Income" icon="arrow-down-right" accent="green" value={money(now?.inflow)}
                    delta={pctChange(now?.inflow ?? 0, prev?.inflow ?? 0)} footnote={`${monthLabel} · LAST MONTH ${money(prev?.inflow)}`} />
                <StatCard label="Spending" icon="arrow-up-right" accent="yellow" value={money(now?.outflow)}
                    delta={(() => { const d = pctChange(now?.outflow ?? 0, prev?.outflow ?? 0); return d && { ...d, positive: !d.positive } })()}
                    footnote={`${monthLabel} · LAST MONTH ${money(prev?.outflow)}`} />
                <StatCard label="Budget used" icon="target" accent="purple"
                    value={budgeted ? `${Math.round((spentInBudget / budgeted) * 100)}%` : "—"}
                    footnote={budgeted ? `${money(spentInBudget)} OF ${money(budgeted)}` : "NO BUDGETS SET"} />
            </div>

            <div className="grid gap-4 xl:grid-cols-[1.2fr_1fr]">
                <BalanceCard accountIds={null} title="Net worth" />
                <CashflowCard accountIds={null} />
            </div>
            <div className="grid gap-4 xl:grid-cols-[1fr_1fr_1.1fr]">
                <CategoryCard accountIds={null} />
                <BudgetCard accountId={null} compact />
                <Panel title="Recent activity" icon="receipt" bodyClassName="px-2 pb-2">
                    {!recent?.length ? <Empty title="No entries yet" /> : (
                        <ul>
                            {recent.map((r) => {
                                const acct = accounts?.find((a) => a.id === r.account_id)
                                return (
                                    <li key={r.id}>
                                        <Link to={`/accounts/${r.account_id}`} className="flex items-center gap-3 px-2 py-2 rounded-md hover:bg-elevated">
                                            <span className="grid place-items-center size-8 rounded-md bg-elevated shrink-0" style={{ color: r.category_color ?? undefined }}>
                                                <Icon name={r.category_icon ?? "circle-help"} size={15} />
                                            </span>
                                            <div className="flex-1 min-w-0">
                                                <div className="text-sm truncate">{r.payee}</div>
                                                <div className="text-[11px] text-foreground-subtle truncate">{acct?.name} · {formatDate(r.occurred_on)}</div>
                                            </div>
                                            <div className="text-right">
                                                <Money value={r.amount} colored signed className="text-sm font-medium" />
                                                <div className="hidden 2xl:block"><CategoryBadge name={r.category_name} color={r.category_color} icon={r.category_icon} /></div>
                                            </div>
                                        </Link>
                                    </li>
                                )
                            })}
                        </ul>
                    )}
                </Panel>
            </div>
        </div>
    )
}

export default Dashboard
