import { useRef, useState } from "react"
import { Link } from "react-router"
import { clsx } from "clsx"
import Panel from "../../components/ui/Panel.tsx"
import Icon from "../../components/ui/Icon.tsx"
import Button from "../../components/global/Button.tsx"
import Money from "../../components/ui/Money.tsx"
import ConfirmDialog from "../../components/ui/ConfirmDialog.tsx"
import { runLegacyImport, useCommitImport, useImports, useUndoImport, type ImportSummary } from "../../lib/api.ts"
import type { Json } from "../../lib/database.types.ts"
import { formatDate, money } from "../../lib/format.ts"
import { friendlyError } from "../../lib/errors.ts"

type Step = { kind: "pick" } | { kind: "checking" } | { kind: "preview"; payload: Json; fileName: string; summary: ImportSummary } | { kind: "done"; summary: ImportSummary }

// Bring in a backup from the 2022 Papa's Ledger app. The server does a full
// dry run first; what's previewed is exactly what will be written.
function Import() {
    const [step, setStep] = useState<Step>({ kind: "pick" })
    const [error, setError] = useState<string | null>(null)
    const [dragging, setDragging] = useState(false)
    const input = useRef<HTMLInputElement>(null)
    const commit = useCommitImport()
    const { data: imports } = useImports()
    const undo = useUndoImport()
    const [undoing, setUndoing] = useState<{ id: string; name: string } | null>(null)

    async function handleFile(file: File) {
        setError(null)
        setStep({ kind: "checking" })
        let payload: Json
        try {
            payload = JSON.parse(await file.text())
        } catch {
            setStep({ kind: "pick" })
            return setError(`“${file.name}” isn’t a readable backup file (it’s not valid JSON).`)
        }
        try {
            const summary = await runLegacyImport(payload, file.name, true)
            setStep({ kind: "preview", payload, fileName: file.name, summary })
        } catch (e) {
            setStep({ kind: "pick" })
            setError(friendlyError(e))
        }
    }

    async function confirm() {
        if (step.kind !== "preview") return
        setError(null)
        try {
            const summary = await commit.mutateAsync({ payload: step.payload, fileName: step.fileName })
            setStep({ kind: "done", summary })
        } catch (e) { setError(friendlyError(e)) }
    }

    return (
        <div className="flex flex-col gap-4 max-w-5xl">
            {(step.kind === "pick" || step.kind === "checking") && (
                <Panel title="Import from the old Papa’s Ledger" icon="upload">
                    <p className="text-sm text-foreground-muted mb-4">
                        In the old app, use <b className="text-foreground">Save Backup</b> from the menu. It creates a file named like <code className="text-foreground">papasledgerBackup11242026-1830.json</code>. Choose that file here. Nothing is saved until you’ve reviewed it and clicked Import.
                    </p>
                    <button type="button" onClick={() => input.current?.click()}
                        onDragOver={(e) => { e.preventDefault(); setDragging(true) }} onDragLeave={() => setDragging(false)}
                        onDrop={(e) => { e.preventDefault(); setDragging(false); const f = e.dataTransfer.files[0]; if (f) handleFile(f) }}
                        disabled={step.kind === "checking"}
                        className={clsx("w-full flex flex-col items-center gap-3 py-12 rounded-xl border-2 border-dashed transition-colors cursor-pointer",
                            dragging ? "border-blue bg-blue/5" : "border-border-strong hover:border-blue/60 hover:bg-elevated/40")}>
                        <span className="grid place-items-center size-12 rounded-full bg-blue/15 text-blue">
                            <Icon name={step.kind === "checking" ? "circle" : "file-json"} size={22} className={step.kind === "checking" ? "animate-ping" : ""} />
                        </span>
                        <span className="text-sm font-medium">{step.kind === "checking" ? "Checking the file…" : "Choose a backup file or drop it here"}</span>
                        <span className="text-xs text-foreground-subtle">.json files from Papa’s Ledger (2022)</span>
                    </button>
                    <input ref={input} type="file" accept=".json,application/json" hidden
                        onChange={(e) => { const f = e.target.files?.[0]; e.target.value = ""; if (f) handleFile(f) }} />
                    {error && <p className="mt-4 flex items-start gap-2 text-sm text-red"><Icon name="circle-alert" size={16} className="mt-0.5 shrink-0" />{error}</p>}
                </Panel>
            )}

            {step.kind === "preview" && (
                <>
                    <Panel title={`Review: ${step.fileName}`} icon="eye"
                        actions={<span className="text-xs text-foreground-subtle">Dates read in {step.summary.timezone}</span>}>
                        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mb-4">
                            {[
                                ["Accounts", step.summary.totals.accounts],
                                ["Entries", step.summary.totals.transactions],
                                ["Register notes", step.summary.totals.notes],
                                ["Combined balance", money(step.summary.totals.ending_balance)],
                            ].map(([l, v]) => (
                                <div key={l} className="rounded-lg bg-elevated px-3 py-2.5">
                                    <div className="text-[11px] text-foreground-subtle">{l}</div>
                                    <div className="text-lg font-semibold tabular">{v}</div>
                                </div>
                            ))}
                        </div>
                        <div className="overflow-x-auto -mx-4">
                            <table className="w-full text-sm">
                                <thead className="text-xs text-foreground-subtle">
                                    <tr className="border-b border-border">
                                        <th className="text-left font-medium px-4 py-2">Account</th>
                                        <th className="text-left font-medium px-2 py-2">Opened</th>
                                        <th className="text-right font-medium px-2 py-2">Opening</th>
                                        <th className="text-right font-medium px-2 py-2">Entries</th>
                                        <th className="text-left font-medium px-2 py-2">Date range</th>
                                        <th className="text-right font-medium px-2 py-2">Notes</th>
                                        <th className="text-right font-medium px-4 py-2">Balance</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {step.summary.accounts.map((a) => (
                                        <tr key={a.name} className="border-b border-border/50 last:border-0">
                                            <td className="px-4 py-2.5 font-medium">{a.name}{a.name !== a.original_name && <span className="ml-1 text-xs text-orange">(renamed)</span>}</td>
                                            <td className="px-2 py-2.5 tabular">{formatDate(a.opening_date)}</td>
                                            <td className="px-2 py-2.5 text-right"><Money value={a.opening_balance} /></td>
                                            <td className="px-2 py-2.5 text-right tabular">{a.transactions}{a.skipped > 0 && <span className="text-orange"> (−{a.skipped})</span>}</td>
                                            <td className="px-2 py-2.5 tabular text-foreground-muted">{a.first_date ? `${formatDate(a.first_date)} – ${formatDate(a.last_date)}` : "—"}</td>
                                            <td className="px-2 py-2.5 text-right tabular">{a.notes}</td>
                                            <td className="px-4 py-2.5 text-right font-medium"><Money value={a.ending_balance} className={a.ending_balance < 0 ? "text-red" : undefined} /></td>
                                        </tr>
                                    ))}
                                </tbody>
                            </table>
                        </div>
                    </Panel>

                    {(step.summary.warnings.length > 0 || step.summary.new_categories.length > 0) && (
                        <Panel title="Things to know" icon="info">
                            <ul className="space-y-2 text-sm">
                                {step.summary.new_categories.length > 0 && (
                                    <li className="flex gap-2"><Icon name="tag" size={15} className="mt-0.5 text-blue shrink-0" />
                                        <span>New categories will be created: <b>{step.summary.new_categories.join(", ")}</b>.</span></li>
                                )}
                                {step.summary.warnings.map((w, i) => (
                                    <li key={i} className="flex gap-2"><Icon name="circle-alert" size={15} className="mt-0.5 text-orange shrink-0" />
                                        <span><b>{w.account}:</b> <span className="text-foreground-muted">{w.message}</span></span></li>
                                ))}
                            </ul>
                        </Panel>
                    )}

                    {error && <p className="text-sm text-red">{error}</p>}
                    <div className="flex justify-end gap-2">
                        <Button label="Choose a different file" onClick={() => { setStep({ kind: "pick" }); setError(null) }} />
                        <Button label={`Import ${step.summary.totals.accounts} account${step.summary.totals.accounts === 1 ? "" : "s"}`} icon="check"
                            variant="filled" color="blue" loading={commit.isPending} onClick={confirm} />
                    </div>
                </>
            )}

            {step.kind === "done" && (
                <Panel>
                    <div className="flex flex-col items-center text-center gap-3 py-8">
                        <span className="grid place-items-center size-12 rounded-full bg-green/15 text-green"><Icon name="circle-check" size={24} /></span>
                        <h2 className="text-lg font-semibold">Import complete</h2>
                        <p className="text-sm text-foreground-muted">
                            {step.summary.totals.accounts} accounts, {step.summary.totals.transactions} entries and {step.summary.totals.notes} register notes were added.
                        </p>
                        <div className="flex gap-2 mt-2">
                            <Link to="/dashboard"><Button label="Go to dashboard" variant="filled" color="blue" /></Link>
                            <Button label="Import another file" onClick={() => setStep({ kind: "pick" })} />
                        </div>
                    </div>
                </Panel>
            )}

            {!!imports?.length && (
                <Panel title="Past imports" icon="receipt" bodyClassName="px-2 pb-2">
                    <ul>
                        {imports.map((imp) => {
                            const s = imp.summary as unknown as ImportSummary
                            return (
                                <li key={imp.id} className="flex items-center gap-3 px-2 py-2.5 rounded-md hover:bg-elevated/60">
                                    <Icon name="file-json" size={16} className="text-foreground-muted" />
                                    <div className="flex-1 min-w-0">
                                        <div className="text-sm truncate">{imp.file_name ?? "Backup"}</div>
                                        <div className="text-xs text-foreground-subtle">
                                            {new Date(imp.imported_at).toLocaleString()} · {s.accounts.map((a) => a.name).join(", ")}
                                        </div>
                                    </div>
                                    <Button size="sm" icon="undo-2" label="Undo" color="red"
                                        onClick={() => setUndoing({ id: imp.id, name: imp.file_name ?? "this import" })} />
                                </li>
                            )
                        })}
                    </ul>
                </Panel>
            )}

            <ConfirmDialog open={!!undoing} danger title="Undo this import?" confirmLabel="Remove imported accounts"
                busy={undo.isPending} error={undo.error ? friendlyError(undo.error) : null}
                message={<>Every account created by <b className="text-foreground">{undoing?.name}</b> will be deleted, including any entries you’ve added to them since. Categories are kept.</>}
                onClose={() => { setUndoing(null); undo.reset() }}
                onConfirm={async () => { await undo.mutateAsync(undoing!.id); setUndoing(null) }} />
        </div>
    )
}

export default Import
