import { useMemo, useState } from "react"
import { clsx } from "clsx"
import Icon from "../ui/Icon.tsx"
import Money from "../ui/Money.tsx"
import Empty from "../ui/Empty.tsx"
import Spinner from "../ui/Spinner.tsx"
import CategoryBadge from "../ui/CategoryBadge.tsx"
import ConfirmDialog from "../ui/ConfirmDialog.tsx"
import TransactionModal from "./TransactionModal.tsx"
import { useDeleteTransaction, useLedger, useLedgerMonths, useToggleReconciled, type LedgerEntry } from "../../lib/api.ts"
import { formatDate, money, MONTH_NAMES } from "../../lib/format.ts"
import { friendlyError } from "../../lib/errors.ts"

// The register: Year tabs, then Month tabs (only months that have entries,
// newest selected by default — exactly like the legacy app), then the table.
function LedgerTable({ accountId, onAdd }: { accountId: string; onAdd: () => void }) {
    const { data: months, isLoading: monthsLoading } = useLedgerMonths(accountId)
    const years = useMemo(() => [...new Set((months ?? []).map((m) => m.month.slice(0, 4)))], [months])
    const [pickedYear, setYear] = useState<string | null>(null)
    const [pickedMonth, setMonth] = useState<string | null>(null)

    // Selection falls back to the newest month whenever the picked one no
    // longer exists (first load, or its last entry was deleted/moved).
    const valid = !!pickedMonth && !!months?.some((x) => x.month === pickedMonth)
    const month = valid ? pickedMonth : months?.at(-1)?.month ?? null
    const year = valid && pickedYear ? pickedYear : month?.slice(0, 4) ?? null

    const monthsInYear = (months ?? []).filter((m) => m.month.startsWith(year ?? "----"))
    const { data: rows, isLoading, isFetching } = useLedger(accountId, month)
    const toggle = useToggleReconciled()
    const del = useDeleteTransaction()
    const [editing, setEditing] = useState<LedgerEntry | null>(null)
    const [deleting, setDeleting] = useState<LedgerEntry | null>(null)

    function pickYear(y: string) {
        setYear(y)
        const inYear = (months ?? []).filter((m) => m.month.startsWith(y))
        setMonth(inYear[inYear.length - 1]?.month ?? null)
    }

    if (monthsLoading) return <Spinner />
    if (!months?.length) return <Empty icon="book-open" title="No entries yet"><button className="text-blue hover:underline cursor-pointer" onClick={onAdd}>Add the first entry</button></Empty>

    const monthIn = rows?.filter((r) => !r.is_opening_balance && r.amount > 0).reduce((s, r) => s + r.amount, 0) ?? 0
    const monthOut = rows?.filter((r) => r.amount < 0).reduce((s, r) => s - r.amount, 0) ?? 0

    return (
        <div className="flex flex-col min-h-0">
            <div className="flex flex-col gap-2 px-4 pb-3 border-b border-border">
                <div className="flex gap-1 overflow-x-auto">
                    {years.map((y) => (
                        <button key={y} onClick={() => pickYear(y)}
                            className={clsx("px-3 h-7 rounded-md text-sm font-medium tabular cursor-pointer transition-colors",
                                y === year ? "bg-active text-foreground ring-1 ring-border-strong" : "text-foreground-muted hover:text-foreground hover:bg-elevated")}>
                            {y}
                        </button>
                    ))}
                </div>
                <div className="flex gap-1 overflow-x-auto">
                    {monthsInYear.map((m) => (
                        <button key={m.month} onClick={() => setMonth(m.month)}
                            className={clsx("relative px-2.5 h-7 text-xs font-medium cursor-pointer transition-colors whitespace-nowrap",
                                m.month === month ? "text-blue" : "text-foreground-muted hover:text-foreground")}>
                            {MONTH_NAMES[Number(m.month.slice(5, 7)) - 1]}
                            {m.month === month && <span className="absolute inset-x-2 -bottom-0.5 h-0.5 rounded-full bg-blue" />}
                        </button>
                    ))}
                </div>
            </div>

            <div className={clsx("overflow-auto transition-opacity", isFetching && "opacity-70")}>
                <table className="w-full text-sm min-w-[820px]">
                    <thead className="sticky top-0 z-[1] bg-card text-xs text-foreground-subtle">
                        <tr className="border-b border-border">
                            <th className="w-12 px-3 py-2.5 font-medium text-center">Rec.</th>
                            <th className="w-24 px-2 py-2.5 font-medium text-left">Date</th>
                            <th className="w-16 px-2 py-2.5 font-medium text-left">Chk #</th>
                            <th className="px-2 py-2.5 font-medium text-left">Payee</th>
                            <th className="w-44 px-2 py-2.5 font-medium text-left">Category</th>
                            <th className="w-28 px-2 py-2.5 font-medium text-right">Debit</th>
                            <th className="w-28 px-2 py-2.5 font-medium text-right">Credit</th>
                            <th className="w-32 px-2 py-2.5 font-medium text-right">Balance</th>
                            <th className="w-20 px-3" />
                        </tr>
                    </thead>
                    <tbody>
                        {isLoading && !rows ? null : rows?.map((r) => {
                            const locked = r.reconciled || r.is_opening_balance
                            return (
                                <tr key={r.id} className={clsx("group border-b border-border/50 hover:bg-elevated/70 transition-colors", r.reconciled && "text-foreground-muted")}>
                                    <td className="px-3 py-2 text-center">
                                        <button
                                            disabled={r.is_opening_balance || toggle.isPending && toggle.variables?.id === r.id}
                                            onClick={() => toggle.mutate({ id: r.id, reconciled: !r.reconciled })}
                                            title={r.is_opening_balance ? "Opening balance" : r.reconciled ? "Reconciled — click to undo" : "Mark as reconciled"}
                                            className={clsx("grid place-items-center size-5 mx-auto rounded-[5px] border transition-colors cursor-pointer disabled:cursor-default",
                                                r.reconciled ? "bg-green/90 border-green text-background" : "border-border-strong hover:border-green")}>
                                            {r.reconciled && <Icon name="check" size={13} strokeWidth={3} />}
                                        </button>
                                    </td>
                                    <td className="px-2 py-2 tabular">{formatDate(r.occurred_on)}</td>
                                    <td className="px-2 py-2 tabular text-foreground-muted">{r.check_num}</td>
                                    <td className="px-2 py-2">
                                        <div className={clsx("truncate max-w-[22rem]", r.is_opening_balance ? "italic" : "text-foreground")}>{r.payee}</div>
                                        {r.memo && <div className="text-xs text-foreground-subtle truncate max-w-[22rem]">{r.memo}</div>}
                                    </td>
                                    <td className="px-2 py-2">{!r.is_opening_balance && <CategoryBadge name={r.category_name} color={r.category_color} icon={r.category_icon} />}</td>
                                    <td className="px-2 py-2 text-right">{r.amount < 0 && <Money value={-r.amount} className="text-red" />}</td>
                                    <td className="px-2 py-2 text-right">{r.amount > 0 && <Money value={r.amount} className="text-green" />}</td>
                                    <td className="px-2 py-2 text-right font-medium">
                                        <Money value={r.running_balance} className={(r.running_balance ?? 0) < 0 ? "text-red font-semibold" : undefined} />
                                    </td>
                                    <td className="px-3 py-2">
                                        {!locked && (
                                            <div className="flex justify-end gap-0.5 opacity-0 group-hover:opacity-100 focus-within:opacity-100 transition-opacity">
                                                <button onClick={() => setEditing(r)} className="p-1.5 rounded text-foreground-muted hover:text-foreground hover:bg-active cursor-pointer" aria-label="Edit entry"><Icon name="pencil" size={14} /></button>
                                                <button onClick={() => setDeleting(r)} className="p-1.5 rounded text-foreground-muted hover:text-red hover:bg-red/10 cursor-pointer" aria-label="Delete entry"><Icon name="trash-2" size={14} /></button>
                                            </div>
                                        )}
                                    </td>
                                </tr>
                            )
                        })}
                    </tbody>
                    {rows && rows.length > 0 && (
                        <tfoot>
                            <tr className="text-xs text-foreground-muted">
                                <td colSpan={5} className="px-3 py-2.5 text-right">{month && `${MONTH_NAMES[Number(month.slice(5, 7)) - 1]} totals`}</td>
                                <td className="px-2 py-2.5 text-right tabular text-red">{money(monthOut)}</td>
                                <td className="px-2 py-2.5 text-right tabular text-green">{money(monthIn)}</td>
                                <td className="px-2 py-2.5 text-right tabular">{money(rows[rows.length - 1].running_balance)}</td>
                                <td />
                            </tr>
                        </tfoot>
                    )}
                </table>
            </div>

            <TransactionModal open={!!editing} entry={editing} accountId={accountId} onClose={() => setEditing(null)} />
            <ConfirmDialog open={!!deleting} danger title="Delete this entry?" confirmLabel="Delete"
                busy={del.isPending} error={del.error ? friendlyError(del.error) : null}
                message={deleting && <>{formatDate(deleting.occurred_on)} · <b className="text-foreground">{deleting.payee}</b> · {money(deleting.amount)}</>}
                onClose={() => { setDeleting(null); del.reset() }}
                onConfirm={async () => { await del.mutateAsync(deleting!.id); setDeleting(null) }} />
        </div>
    )
}

export default LedgerTable
