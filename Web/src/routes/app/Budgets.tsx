import { useMemo, useState } from "react"
import { clsx } from "clsx"
import Panel from "../../components/ui/Panel.tsx"
import Icon from "../../components/ui/Icon.tsx"
import Button from "../../components/global/Button.tsx"
import ProgressBar from "../../components/ui/ProgressBar.tsx"
import Empty from "../../components/ui/Empty.tsx"
import Modal from "../../components/ui/Modal.tsx"
import Gauge from "../../components/charts/Gauge.tsx"
import { Field, MoneyInput, Select } from "../../components/ui/Field.tsx"
import { useAccounts, useBudgetStatus, useCategories, useCategoryTotals, useDeleteBudget, useSaveBudget, type BudgetStatus } from "../../lib/api.ts"
import { addMonths, formatMonthLong, money, monthEnd, monthStart, today } from "../../lib/format.ts"
import { friendlyError } from "../../lib/errors.ts"

// Monthly category budgets. Scope "All accounts" = user-wide budgets; picking
// an account shows/edits budgets that apply only to that account.
function Budgets() {
    const { data: accounts } = useAccounts()
    const { data: categories } = useCategories()
    const [scope, setScope] = useState<string>("")   // "" = all accounts
    const [month, setMonth] = useState(monthStart(today()))
    const accountId = scope || null
    const { data: rows } = useBudgetStatus(month, accountId)
    const { data: totals } = useCategoryTotals(month, monthEnd(month), accountId ? [accountId] : null)
    const [editing, setEditing] = useState<{ budget?: BudgetStatus; categoryId?: string } | null>(null)

    const budgeted = (rows ?? []).reduce((s, r) => s + r.budgeted, 0)
    const spent = (rows ?? []).reduce((s, r) => s + r.spent, 0)
    const capped = (rows ?? []).reduce((s, r) => s + Math.min(r.spent, r.budgeted), 0)
    const leftPct = budgeted ? ((budgeted - capped) / budgeted) * 100 : 0

    const unbudgeted = useMemo(() => {
        const have = new Set((rows ?? []).map((r) => r.category_id))
        return (totals ?? []).filter((t) => t.spent > 0 && t.category_id && !have.has(t.category_id) && t.kind !== "income")
    }, [rows, totals])

    const isCurrent = month === monthStart(today())
    return (
        <div className="flex flex-col gap-4">
            <div className="flex items-center gap-3 flex-wrap">
                <div className="w-64"><Select value={scope} onChange={(e) => setScope(e.target.value)}>
                    <option value="">All accounts (household)</option>
                    {accounts?.map((a) => <option key={a.id} value={a.id}>{a.name} only</option>)}
                </Select></div>
                <div className="flex items-center gap-1 text-sm">
                    <Button size="sm" icon="chevron-left" onClick={() => setMonth(addMonths(month, -1))} title="Previous month" />
                    <span className="w-36 text-center font-medium">{formatMonthLong(month)}</span>
                    <Button size="sm" icon="chevron-right" disabled={isCurrent} onClick={() => setMonth(addMonths(month, 1))} title="Next month" />
                </div>
                <Button className="ml-auto" label="Add budget" icon="plus" variant="filled" color="blue" onClick={() => setEditing({})} />
            </div>

            <div className="grid gap-4 lg:grid-cols-[280px_1fr]">
                <Panel title="This month" icon="target">
                    <div className="flex flex-col items-center">
                        <Gauge value={leftPct} label={`${Math.round(leftPct)}%`} sublabel="left to spend" size={190} />
                        <dl className="w-full mt-2 space-y-1.5 text-sm">
                            <div className="flex justify-between"><dt className="text-foreground-muted">Budgeted</dt><dd className="tabular">{money(budgeted)}</dd></div>
                            <div className="flex justify-between"><dt className="text-foreground-muted">Spent</dt><dd className="tabular">{money(spent)}</dd></div>
                            <div className="flex justify-between border-t border-border pt-1.5"><dt className="text-foreground-muted">Remaining</dt>
                                <dd className={clsx("tabular font-medium", budgeted - spent < 0 ? "text-red" : "text-green")}>{money(budgeted - spent)}</dd></div>
                        </dl>
                    </div>
                </Panel>

                <Panel title={accountId ? `Budgets for ${accounts?.find((a) => a.id === accountId)?.name}` : "Household budgets"} icon="list-filter" bodyClassName="px-2 pb-2">
                    {!rows?.length ? (
                        <Empty icon="target" title="No budgets here yet">
                            Set a monthly limit for a category{accountId ? " on this account" : ", counted across all accounts"}.
                        </Empty>
                    ) : (
                        <ul>
                            {rows.map((r) => {
                                const over = r.spent > r.budgeted
                                return (
                                    <li key={r.budget_id} className="group grid grid-cols-[2rem_1fr_auto] items-center gap-x-3 gap-y-1.5 px-2 py-3 rounded-md hover:bg-elevated/60">
                                        <span className="grid place-items-center size-8 rounded-md row-span-2" style={{ backgroundColor: `${r.color}22`, color: r.color }}><Icon name={r.icon} size={15} /></span>
                                        <div className="flex items-center gap-2 min-w-0">
                                            <span className="text-sm font-medium truncate">{r.name}</span>
                                            {over && <span className="inline-flex items-center gap-1 text-[11px] text-red"><Icon name="circle-alert" size={11} />Over by {money(r.spent - r.budgeted)}</span>}
                                            {!over && (r.pct ?? 0) >= 85 && <span className="inline-flex items-center gap-1 text-[11px] text-orange"><Icon name="circle-alert" size={11} />Almost there</span>}
                                        </div>
                                        <div className="flex items-center gap-2 text-sm tabular">
                                            <span className={over ? "text-red font-medium" : ""}>{money(r.spent)}</span>
                                            <span className="text-foreground-subtle">of {money(r.budgeted)}</span>
                                            <button onClick={() => setEditing({ budget: r })} className="p-1 rounded text-foreground-subtle opacity-0 group-hover:opacity-100 hover:text-foreground hover:bg-active cursor-pointer" aria-label="Edit budget"><Icon name="pencil" size={13} /></button>
                                        </div>
                                        <ProgressBar pct={r.pct ?? 0} color={r.color} className="col-span-2" />
                                    </li>
                                )
                            })}
                        </ul>
                    )}
                </Panel>
            </div>

            {unbudgeted.length > 0 && (
                <Panel title="Spending without a budget" icon="info" bodyClassName="px-2 pb-2">
                    <ul className="grid sm:grid-cols-2 xl:grid-cols-3 gap-1">
                        {unbudgeted.map((t) => (
                            <li key={t.category_id} className="flex items-center gap-3 px-2 py-2 rounded-md hover:bg-elevated/60">
                                <span style={{ color: t.color }}><Icon name={t.icon} size={15} /></span>
                                <span className="flex-1 text-sm truncate">{t.name}</span>
                                <span className="text-sm tabular text-foreground-muted">{money(t.spent)}</span>
                                <Button size="sm" label="Budget it" onClick={() => setEditing({ categoryId: t.category_id! })} />
                            </li>
                        ))}
                    </ul>
                </Panel>
            )}

            <BudgetModal open={!!editing} onClose={() => setEditing(null)} accountId={accountId}
                budget={editing?.budget} presetCategoryId={editing?.categoryId}
                takenIds={(rows ?? []).map((r) => r.category_id)}
                categories={(categories ?? []).filter((c) => !c.archived)} />
        </div>
    )
}

function BudgetModal({ open, onClose, accountId, budget, presetCategoryId, takenIds, categories }: {
    open: boolean; onClose: () => void; accountId: string | null; budget?: BudgetStatus; presetCategoryId?: string
    takenIds: string[]; categories: { id: string; name: string; kind: string }[]
}) {
    const save = useSaveBudget()
    const del = useDeleteBudget()
    const [categoryId, setCategoryId] = useState("")
    const [amount, setAmount] = useState("")
    const [error, setError] = useState<string | null>(null)
    const [lastOpen, setLastOpen] = useState(false)
    if (open !== lastOpen) {
        setLastOpen(open)
        if (open) { setError(null); setCategoryId(budget?.category_id ?? presetCategoryId ?? ""); setAmount(budget ? String(budget.budgeted) : "") }
    }
    const options = categories.filter((c) => c.kind === "expense" && (c.id === budget?.category_id || !takenIds.includes(c.id)))

    async function submit() {
        if (!categoryId) return setError("Pick a category.")
        if (amount === "" || Number(amount) < 0) return setError("Enter a monthly amount.")
        try {
            await save.mutateAsync({ id: budget?.budget_id, category_id: categoryId, account_id: accountId, amount: Number(amount) })
            onClose()
        } catch (e) { setError(friendlyError(e)) }
    }

    return (
        <Modal open={open} onClose={onClose} title={budget ? `Edit ${budget.name} budget` : "Add monthly budget"} width="sm"
            footer={<>
                {budget && <Button label="Remove" color="red" icon="trash-2" className="mr-auto" loading={del.isPending}
                    onClick={async () => { await del.mutateAsync(budget.budget_id); onClose() }} />}
                <Button label="Cancel" onClick={onClose} />
                <Button label="Save" variant="filled" color="blue" loading={save.isPending} onClick={submit} />
            </>}>
            <div className="grid gap-4">
                <Field label="Category">
                    <Select value={categoryId} onChange={(e) => setCategoryId(e.target.value)} disabled={!!budget}>
                        <option value="">Choose…</option>
                        {options.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
                    </Select>
                </Field>
                <Field label="Monthly limit" hint={accountId ? "Counts spending in this account only." : "Counts spending across all accounts."}>
                    <MoneyInput value={amount} onChange={setAmount} autoFocus />
                </Field>
                {error && <p className="text-sm text-red">{error}</p>}
            </div>
        </Modal>
    )
}

export default Budgets
