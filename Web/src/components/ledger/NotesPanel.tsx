import { useState } from "react"
import { useResetOnOpen } from "../../lib/useResetOnOpen.ts"
import { clsx } from "clsx"
import Panel from "../ui/Panel.tsx"
import Modal from "../ui/Modal.tsx"
import Button from "../global/Button.tsx"
import Icon from "../ui/Icon.tsx"
import Empty from "../ui/Empty.tsx"
import Money from "../ui/Money.tsx"
import ConfirmDialog from "../ui/ConfirmDialog.tsx"
import { Field, Input, MoneyInput } from "../ui/Field.tsx"
import { useAddNote, useDeleteNote, useNotes, type Account, type Note } from "../../lib/api.ts"
import { formatDate, money, today } from "../../lib/format.ts"
import { friendlyError } from "../../lib/errors.ts"

// Register (reconciliation) notes — same math and meaning as the legacy app:
// Difference = Checkbook + Outstanding − Bank.
function NotesPanel({ account }: { account: Account }) {
    const { data: notes } = useNotes(account.id)
    const [adding, setAdding] = useState(false)
    const [help, setHelp] = useState(false)
    const [deleting, setDeleting] = useState<Note | null>(null)
    const del = useDeleteNote()

    return (
        <Panel title="Register notes" icon="notebook-pen" bodyClassName="px-0 pb-2"
            actions={<>
                <Button size="sm" icon="info" label="How it works" onClick={() => setHelp(true)} />
                <Button size="sm" icon="plus" label="Add note" variant="filled" color="blue" onClick={() => setAdding(true)} />
            </>}>
            {!notes?.length ? <Empty icon="notebook-pen" title="No register notes yet">When your bank statement arrives, add a note to compare it with your register.</Empty> : (
                <div className="overflow-x-auto">
                    <table className="w-full text-sm">
                        <thead className="text-xs text-foreground-subtle">
                            <tr className="border-b border-border">
                                <th className="text-left font-medium px-4 py-2">Date</th>
                                <th className="text-right font-medium px-4 py-2">Checkbook</th>
                                <th className="text-right font-medium px-4 py-2">Outstanding</th>
                                <th className="text-right font-medium px-4 py-2">Bank</th>
                                <th className="text-right font-medium px-4 py-2">Difference</th>
                                <th className="w-10" />
                            </tr>
                        </thead>
                        <tbody>
                            {notes.map((n) => (
                                <tr key={n.id} className="border-b border-border/60 last:border-0 hover:bg-elevated/60 group">
                                    <td className="px-4 py-2 tabular">{formatDate(n.noted_on)}</td>
                                    <td className="px-4 py-2 text-right"><Money value={n.checkbook_balance} /></td>
                                    <td className="px-4 py-2 text-right"><Money value={n.outstanding_total} /></td>
                                    <td className="px-4 py-2 text-right"><Money value={n.bank_balance} /></td>
                                    <td className="px-4 py-2 text-right">
                                        <span className={clsx("inline-flex items-center gap-1 tabular font-medium rounded px-1.5 py-0.5",
                                            (n.difference ?? 0) === 0 ? "text-foreground-muted" : (n.difference ?? 0) > 0 ? "text-green bg-green/10" : "text-red bg-red/10")}>
                                            {(n.difference ?? 0) === 0 && <Icon name="check" size={12} />}{money(n.difference)}
                                        </span>
                                    </td>
                                    <td className="pr-3 text-right">
                                        <button onClick={() => setDeleting(n)} className="p-1 rounded text-foreground-subtle opacity-0 group-hover:opacity-100 hover:text-red hover:bg-red/10 cursor-pointer" aria-label="Delete note">
                                            <Icon name="trash-2" size={14} />
                                        </button>
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            )}
            <NoteModal open={adding} onClose={() => setAdding(false)} account={account} />
            <ConfirmDialog open={!!deleting} danger title="Delete this note?" confirmLabel="Delete" busy={del.isPending}
                message={`Register note from ${formatDate(deleting?.noted_on)} will be removed.`}
                onClose={() => setDeleting(null)}
                onConfirm={async () => { await del.mutateAsync(deleting!.id); setDeleting(null) }} />
            <Modal open={help} onClose={() => setHelp(false)} title="Register notes" footer={<Button label="Got it" variant="filled" color="blue" onClick={() => setHelp(false)} />}>
                <div className="space-y-3 text-sm text-foreground-muted leading-relaxed">
                    <p>When you add a note, the <b className="text-foreground">Checkbook balance</b> is filled in with the account’s current balance, and <b className="text-foreground">Outstanding</b> with the total of every entry you haven’t ticked as reconciled. You can change either before saving.</p>
                    <p>Type in the <b className="text-foreground">Bank balance</b> from your statement. The <b className="text-foreground">Difference</b> is Checkbook + Outstanding − Bank:</p>
                    <p className="rounded-md bg-green/10 text-green px-3 py-2"><b>Green:</b> your register shows more than the bank.</p>
                    <p className="rounded-md bg-red/10 text-red px-3 py-2"><b>Red:</b> the bank shows more than your register.</p>
                    <p className="rounded-md bg-elevated px-3 py-2 text-foreground">$0.00 means everything matches.</p>
                </div>
            </Modal>
        </Panel>
    )
}

function NoteModal({ open, onClose, account }: { open: boolean; onClose: () => void; account: Account }) {
    const add = useAddNote()
    const [date, setDate] = useState(today())
    const [cb, setCb] = useState("")
    const [out, setOut] = useState("")
    const [bank, setBank] = useState("")
    const [error, setError] = useState<string | null>(null)

    useResetOnOpen(open, account.id, () => {
        setError(null); setDate(today()); setBank("")
        setCb((account.current_balance ?? 0).toFixed(2))
        setOut((account.outstanding_total ?? 0).toFixed(2))
    })

    const diff = Number(cb || 0) + Number(out || 0) - Number(bank || 0)

    async function submit() {
        if (bank === "") return setError("Enter the balance shown on your bank statement.")
        try {
            await add.mutateAsync({ account_id: account.id, noted_on: date, checkbook_balance: Number(cb || 0), outstanding_total: Number(out || 0), bank_balance: Number(bank) })
            onClose()
        } catch (e) { setError(friendlyError(e)) }
    }

    return (
        <Modal open={open} onClose={onClose} title="Add register note" width="sm"
            footer={<><Button label="Cancel" onClick={onClose} /><Button label="Save note" variant="filled" color="blue" loading={add.isPending} onClick={submit} /></>}>
            <div className="grid gap-4">
                <Field label="Date"><Input type="date" value={date} onChange={(e) => setDate(e.target.value)} /></Field>
                <Field label="Checkbook balance"><MoneyInput value={cb} onChange={setCb} allowNegative /></Field>
                <Field label="Outstanding items" hint="Total of entries not yet reconciled."><MoneyInput value={out} onChange={setOut} allowNegative /></Field>
                <Field label="Bank balance"><MoneyInput value={bank} onChange={setBank} allowNegative autoFocus /></Field>
                <div className="flex items-center justify-between rounded-md bg-elevated px-3 py-2.5 text-sm">
                    <span className="text-foreground-muted">Difference</span>
                    <span className={clsx("tabular font-semibold", bank === "" ? "text-foreground-subtle" : Math.abs(diff) < 0.005 ? "text-foreground" : diff > 0 ? "text-green" : "text-red")}>{bank === "" ? "—" : money(diff)}</span>
                </div>
                {error && <p className="text-sm text-red">{error}</p>}
            </div>
        </Modal>
    )
}

export default NotesPanel
