import { useState } from "react"
import { useParams, useSearchParams } from "react-router"
import { clsx } from "clsx"
import Button from "../../components/global/Button.tsx"
import Icon from "../../components/ui/Icon.tsx"
import Money from "../../components/ui/Money.tsx"
import Spinner from "../../components/ui/Spinner.tsx"
import Empty from "../../components/ui/Empty.tsx"
import LedgerTable from "../../components/ledger/LedgerTable.tsx"
import TransactionModal from "../../components/ledger/TransactionModal.tsx"
import AccountModal from "../../components/ledger/AccountModal.tsx"
import { ACCOUNT_ICON } from "../../lib/accountKinds.ts"
import NotesPanel from "../../components/ledger/NotesPanel.tsx"
import BalanceCard from "../../components/insights/BalanceCard.tsx"
import CashflowCard from "../../components/insights/CashflowCard.tsx"
import CategoryCard from "../../components/insights/CategoryCard.tsx"
import BudgetCard from "../../components/insights/BudgetCard.tsx"
import { useAccount } from "../../lib/api.ts"

type Tab = "ledger" | "insights" | "notes"
const TABS: { id: Tab; label: string; icon: "book-open" | "chart-column" | "notebook-pen" }[] = [
    { id: "ledger", label: "Ledger", icon: "book-open" },
    { id: "insights", label: "Insights", icon: "chart-column" },
    { id: "notes", label: "Register notes", icon: "notebook-pen" },
]

function AccountPage() {
    const { accountId } = useParams()
    const { data: account, isLoading } = useAccount(accountId)
    const [params, setParams] = useSearchParams()
    const tab = (params.get("tab") as Tab) || "ledger"
    const [adding, setAdding] = useState(false)
    const [editingAccount, setEditingAccount] = useState(false)

    if (isLoading) return <Spinner />
    if (!account) return <Empty icon="circle-help" title="Account not found">It may have been deleted on another device.</Empty>

    const ids = [account.id]
    return (
        <div className="flex flex-col gap-4 h-full min-h-0">
            <div className="flex items-start gap-4 flex-wrap">
                <div className="flex items-center gap-3 mr-auto">
                    <span className="grid place-items-center size-11 rounded-lg" style={{ backgroundColor: `${account.color}22`, color: account.color ?? undefined }}>
                        <Icon name={ACCOUNT_ICON[account.kind ?? "other"]} size={20} />
                    </span>
                    <div>
                        <h1 className="text-xl font-semibold flex items-center gap-2">
                            {account.name}
                            <button onClick={() => setEditingAccount(true)} className="p-1 rounded text-foreground-subtle hover:text-foreground hover:bg-elevated cursor-pointer" aria-label="Account settings"><Icon name="settings" size={15} /></button>
                        </h1>
                        <p className="text-xs text-foreground-muted capitalize">{account.kind} account</p>
                    </div>
                </div>
                <div className="flex gap-6 text-right">
                    <div><div className="text-[11px] text-foreground-subtle uppercase tracking-wide">Current</div><Money value={account.current_balance} className={clsx("text-xl font-semibold", (account.current_balance ?? 0) < 0 && "text-red")} /></div>
                    <div><div className="text-[11px] text-foreground-subtle uppercase tracking-wide">Reconciled</div><Money value={account.reconciled_balance} className="text-xl text-foreground-muted" /></div>
                    <div><div className="text-[11px] text-foreground-subtle uppercase tracking-wide">Outstanding</div>
                        <div className="text-xl text-foreground-muted tabular">{account.unreconciled_count ?? 0} <span className="text-xs">items</span></div></div>
                </div>
                <Button label="Add entry" icon="plus" variant="filled" color="blue" onClick={() => setAdding(true)} />
            </div>

            <div className="flex gap-1 border-b border-border">
                {TABS.map((t) => (
                    <button key={t.id} onClick={() => setParams(t.id === "ledger" ? {} : { tab: t.id }, { replace: true })}
                        className={clsx("relative flex items-center gap-2 px-3 h-10 text-sm font-medium cursor-pointer transition-colors",
                            tab === t.id ? "text-foreground" : "text-foreground-muted hover:text-foreground")}>
                        <Icon name={t.icon} size={15} />{t.label}
                        {tab === t.id && <span className="absolute inset-x-2 -bottom-px h-0.5 rounded-full bg-blue" />}
                    </button>
                ))}
            </div>

            {tab === "ledger" && (
                <section className="bg-card border-subtle rounded-lg pt-3 flex-1 min-h-0 flex flex-col">
                    <LedgerTable accountId={account.id} onAdd={() => setAdding(true)} />
                </section>
            )}
            {tab === "insights" && (
                <div className="grid gap-4 xl:grid-cols-2">
                    <BalanceCard accountIds={ids} />
                    <CashflowCard accountIds={ids} />
                    <CategoryCard accountIds={ids} />
                    <BudgetCard accountId={account.id} />
                </div>
            )}
            {tab === "notes" && <NotesPanel account={account} />}

            <TransactionModal open={adding} onClose={() => setAdding(false)} accountId={account.id} />
            <AccountModal open={editingAccount} onClose={() => setEditingAccount(false)} account={account} />
        </div>
    )
}

export default AccountPage
