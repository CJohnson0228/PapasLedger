import { useEffect, useMemo, useRef, useState } from "react"
import { clsx } from "clsx"
import Modal from "../ui/Modal.tsx"
import Button from "../global/Button.tsx"
import Icon from "../ui/Icon.tsx"
import { Field, Input, MoneyInput, Select, Textarea } from "../ui/Field.tsx"
import { useCategories, usePayeeSuggestions, useSaveTransaction, type LedgerEntry } from "../../lib/api.ts"
import { money, today } from "../../lib/format.ts"
import { friendlyError } from "../../lib/errors.ts"
import { useResetOnOpen } from "../../lib/useResetOnOpen.ts"

interface Props {
    open: boolean
    onClose: () => void
    accountId: string
    entry?: LedgerEntry | null     // edit when set
}

type Direction = "payment" | "deposit"

// Add / edit a ledger entry. Mirrors the legacy AddItem/EditItem modals:
// Deposit vs Payment toggle, date, check #, payee, category, amount.
function TransactionModal({ open, onClose, accountId, entry }: Props) {
    const { data: categories } = useCategories()
    const save = useSaveTransaction()
    const [direction, setDirection] = useState<Direction>("payment")
    const [date, setDate] = useState(today())
    const [checkNum, setCheckNum] = useState("")
    const [payee, setPayee] = useState("")
    const [categoryId, setCategoryId] = useState("")
    const [amount, setAmount] = useState("")
    const [memo, setMemo] = useState("")
    const [error, setError] = useState<string | null>(null)
    const [payeeFocused, setPayeeFocused] = useState(false)
    const [debounced, setDebounced] = useState("")
    const touchedCategory = useRef(false)

    useResetOnOpen(open, entry?.id, () => {
        setError(null)
        touchedCategory.current = !!entry
        setDirection(entry && entry.amount > 0 ? "deposit" : "payment")
        setDate(entry?.occurred_on ?? today())
        setCheckNum(entry?.check_num ?? "")
        setPayee(entry?.payee ?? "")
        setCategoryId(entry?.category_id ?? "")
        setAmount(entry ? Math.abs(entry.amount).toFixed(2) : "")
        setMemo(entry?.memo ?? "")
    })

    useEffect(() => {
        const t = setTimeout(() => setDebounced(payee.trim()), 150)
        return () => clearTimeout(t)
    }, [payee])
    const { data: suggestions } = usePayeeSuggestions(debounced, open && payeeFocused && debounced.length > 0)

    const visibleCats = useMemo(
        () => (categories ?? []).filter((c) => !c.archived || c.id === categoryId),
        [categories, categoryId])

    function pickSuggestion(s: { payee: string; category_id: string | null; amount: number }) {
        setPayee(s.payee)
        setPayeeFocused(false)
        if (!touchedCategory.current) setCategoryId(s.category_id ?? "")
        if (!amount) {
            setAmount(Math.abs(s.amount).toFixed(2))
            setDirection(s.amount > 0 ? "deposit" : "payment")
        }
    }

    async function submit(e?: React.FormEvent) {
        e?.preventDefault()
        const n = Number(amount)
        if (!amount || !isFinite(n) || n <= 0) return setError("Enter an amount greater than zero.")
        if (!date) return setError("Pick a date.")
        if (!payee.trim()) return setError("Who was it paid to (or from)?")
        try {
            await save.mutateAsync({
                id: entry?.id,
                account_id: accountId,
                occurred_on: date,
                payee: payee.trim(),
                category_id: categoryId || null,
                check_num: direction === "payment" ? checkNum.trim() || null : null,
                amount: direction === "deposit" ? n : -n,
                memo: memo.trim() || null,
            })
            onClose()
        } catch (err) {
            setError(friendlyError(err))
        }
    }

    const showSuggestions = payeeFocused && (suggestions?.length ?? 0) > 0 &&
        !(suggestions!.length === 1 && suggestions![0].payee === payee)

    return (
        <Modal open={open} onClose={onClose} title={entry ? "Edit entry" : "Add entry"}
            footer={<>
                <Button label="Cancel" onClick={onClose} />
                <Button label={entry ? "Save changes" : direction === "deposit" ? "Add deposit" : "Add payment"}
                    variant="filled" color={direction === "deposit" ? "green" : "blue"}
                    loading={save.isPending} onClick={() => submit()} />
            </>}>
            <form onSubmit={submit} className="grid grid-cols-2 gap-4">
                <div className="col-span-2 grid grid-cols-2 p-1 rounded-lg bg-elevated border border-border">
                    {(["payment", "deposit"] as const).map((d) => (
                        <button key={d} type="button" onClick={() => setDirection(d)}
                            className={clsx("flex items-center justify-center gap-2 h-9 rounded-md text-sm font-medium transition-colors cursor-pointer",
                                direction === d ? (d === "deposit" ? "bg-green/15 text-green ring-1 ring-green/40" : "bg-red/15 text-red ring-1 ring-red/40") : "text-foreground-muted hover:text-foreground")}>
                            <Icon name={d === "deposit" ? "arrow-down-right" : "arrow-up-right"} size={15} />
                            {d === "deposit" ? "Deposit" : "Payment"}
                        </button>
                    ))}
                </div>

                <Field label="Date"><Input type="date" value={date} onChange={(e) => setDate(e.target.value)} required /></Field>
                <Field label="Amount"><MoneyInput value={amount} onChange={setAmount} autoFocus={!entry} /></Field>

                <Field label={direction === "deposit" ? "Received from" : "Paid to"} className="col-span-2">
                    <div className="relative">
                        <Input value={payee} onChange={(e) => setPayee(e.target.value)} maxLength={120}
                            placeholder={direction === "deposit" ? "e.g. Social Security" : "e.g. Kroger"}
                            onFocus={() => setPayeeFocused(true)} onBlur={() => setTimeout(() => setPayeeFocused(false), 150)}
                            autoComplete="off" />
                        {showSuggestions && (
                            <ul className="absolute z-10 mt-1 w-full rounded-md border border-border-strong bg-elevated shadow-xl py-1">
                                {suggestions!.map((s) => {
                                    const cat = categories?.find((c) => c.id === s.category_id)
                                    return (
                                        <li key={s.payee}>
                                            <button type="button" onMouseDown={(e) => e.preventDefault()} onClick={() => pickSuggestion(s)}
                                                className="w-full flex items-center gap-2 px-3 py-1.5 text-sm text-left hover:bg-active cursor-pointer">
                                                <span className="flex-1 truncate">{s.payee}</span>
                                                {cat && <span className="text-xs text-foreground-subtle">{cat.name}</span>}
                                                <span className={clsx("text-xs tabular", s.amount > 0 ? "text-green" : "text-foreground-muted")}>{money(s.amount)}</span>
                                            </button>
                                        </li>
                                    )
                                })}
                            </ul>
                        )}
                    </div>
                </Field>

                <Field label="Category">
                    <Select value={categoryId} onChange={(e) => { touchedCategory.current = true; setCategoryId(e.target.value) }}>
                        <option value="">Uncategorized</option>
                        {visibleCats.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
                    </Select>
                </Field>
                <Field label="Check #">
                    <Input value={checkNum} onChange={(e) => setCheckNum(e.target.value)} disabled={direction === "deposit"} maxLength={20} inputMode="numeric" />
                </Field>

                <Field label="Memo (optional)" className="col-span-2">
                    <Textarea value={memo} onChange={(e) => setMemo(e.target.value)} maxLength={500} rows={2} />
                </Field>

                {error && <p className="col-span-2 text-sm text-red">{error}</p>}
                <button type="submit" hidden />
            </form>
        </Modal>
    )
}

export default TransactionModal
