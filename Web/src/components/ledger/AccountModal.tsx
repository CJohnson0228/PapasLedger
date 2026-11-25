import { useState } from "react"
import { useNavigate } from "react-router"
import { clsx } from "clsx"
import Modal from "../ui/Modal.tsx"
import Button from "../global/Button.tsx"
import ConfirmDialog from "../ui/ConfirmDialog.tsx"
import { Field, Input, MoneyInput, Select } from "../ui/Field.tsx"
import { useDeleteAccount, useSaveAccount, type Account } from "../../lib/api.ts"
import { today } from "../../lib/format.ts"
import { friendlyError } from "../../lib/errors.ts"
import { chartPalette } from "../../theme/tokens.ts"

import { ACCOUNT_KINDS as KINDS } from "../../lib/accountKinds.ts"
import { useResetOnOpen } from "../../lib/useResetOnOpen.ts"

function AccountModal({ open, onClose, account }: { open: boolean; onClose: () => void; account?: Account | null }) {
    const navigate = useNavigate()
    const save = useSaveAccount()
    const del = useDeleteAccount()
    const [name, setName] = useState("")
    const [kind, setKind] = useState("checking")
    const [opening, setOpening] = useState("")
    const [openDate, setOpenDate] = useState(today())
    const [color, setColor] = useState<string>(chartPalette[0])
    const [error, setError] = useState<string | null>(null)
    const [confirmDelete, setConfirmDelete] = useState(false)

    useResetOnOpen(open, account?.id, () => {
        setError(null)
        setName(account?.name ?? "")
        setKind(account?.kind ?? "checking")
        setOpening(account ? String(account.opening_balance ?? 0) : "")
        setOpenDate(account?.opening_date ?? today())
        setColor(account?.color ?? chartPalette[0])
    })

    async function submit(e?: React.FormEvent) {
        e?.preventDefault()
        if (!name.trim()) return setError("Give the account a name.")
        try {
            const id = await save.mutateAsync({
                id: account?.id, name: name.trim(), kind, color,
                opening_balance: Number(opening || 0), opening_date: openDate,
            })
            onClose()
            if (!account) navigate(`/accounts/${id}`)
        } catch (err) { setError(friendlyError(err)) }
    }

    return (
        <>
            <Modal open={open && !confirmDelete} onClose={onClose} title={account ? "Account settings" : "New account"}
                footer={<>
                    {account && <Button label="Delete account" color="red" icon="trash-2" className="mr-auto" onClick={() => setConfirmDelete(true)} />}
                    <Button label="Cancel" onClick={onClose} />
                    <Button label={account ? "Save" : "Create account"} variant="filled" color="blue" loading={save.isPending} onClick={() => submit()} />
                </>}>
                <form onSubmit={submit} className="grid grid-cols-2 gap-4">
                    <Field label="Name" className="col-span-2"><Input value={name} onChange={(e) => setName(e.target.value)} maxLength={60} autoFocus placeholder="e.g. Checking" /></Field>
                    <Field label="Type"><Select value={kind} onChange={(e) => setKind(e.target.value)}>{KINDS.map((k) => <option key={k.value} value={k.value}>{k.label}</option>)}</Select></Field>
                    <Field label="Color">
                        <div className="flex gap-1.5 h-10 items-center">
                            {chartPalette.map((c) => (
                                <button key={c} type="button" onClick={() => setColor(c)} aria-label={`Color ${c}`}
                                    className={clsx("size-6 rounded-full cursor-pointer transition-transform", color === c ? "ring-2 ring-offset-2 ring-offset-paper ring-foreground scale-110" : "hover:scale-110")}
                                    style={{ backgroundColor: c }} />
                            ))}
                        </div>
                    </Field>
                    <Field label="Opening balance" hint="Negative for a credit card or loan balance.">
                        <MoneyInput value={opening} onChange={setOpening} allowNegative />
                    </Field>
                    <Field label="Opening date"><Input type="date" value={openDate} onChange={(e) => setOpenDate(e.target.value)} /></Field>
                    {error && <p className="col-span-2 text-sm text-red">{error}</p>}
                    <button type="submit" hidden />
                </form>
            </Modal>
            <ConfirmDialog open={confirmDelete} danger title="Delete this account?" confirmLabel="Delete forever"
                busy={del.isPending} error={del.error ? friendlyError(del.error) : null}
                onClose={() => setConfirmDelete(false)}
                onConfirm={async () => {
                    await del.mutateAsync(account!.id)
                    setConfirmDelete(false); onClose(); navigate("/")
                }}
                message={<>This permanently deletes <b className="text-foreground">{account?.name}</b>, all {account?.transaction_count ?? 0} of its entries, its register notes and budgets. This can’t be undone.</>} />
        </>
    )
}

export default AccountModal
