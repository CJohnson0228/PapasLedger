import { useState } from "react"
import { clsx } from "clsx"
import Panel from "../../components/ui/Panel.tsx"
import Icon from "../../components/ui/Icon.tsx"
import Button from "../../components/global/Button.tsx"
import Modal from "../../components/ui/Modal.tsx"
import ConfirmDialog from "../../components/ui/ConfirmDialog.tsx"
import { Field, Input, Select } from "../../components/ui/Field.tsx"
import { useCategories, useDeleteCategory, useSaveCategory, type Category, type CategoryKind } from "../../lib/api.ts"
import { friendlyError } from "../../lib/errors.ts"
import { categoryIcons } from "../../theme/tokens.ts"

const SWATCHES = ["#3c70f0", "#8b6cf6", "#1fd67f", "#e2b714", "#fe8b4c", "#f0506e", "#22c3d6", "#e45fb0", "#a3d93b", "#2bb39a", "#6366f1", "#94a3b8", "#f59e0b", "#5fd1a8"]

function Categories() {
    const { data: categories } = useCategories()
    const [editing, setEditing] = useState<Category | "new" | null>(null)
    const groups: { kind: CategoryKind; title: string }[] = [{ kind: "expense", title: "Spending" }, { kind: "income", title: "Income" }]

    return (
        <div className="flex flex-col gap-4 max-w-4xl">
            <div className="flex items-center">
                <p className="text-sm text-foreground-muted">Categories are shared by every account. Archived ones stay on old entries but are hidden from pickers.</p>
                <Button className="ml-auto" label="New category" icon="plus" variant="filled" color="blue" onClick={() => setEditing("new")} />
            </div>
            {groups.map((g) => (
                <Panel key={g.kind} title={g.title} bodyClassName="px-2 pb-2">
                    <ul className="grid sm:grid-cols-2 gap-1">
                        {categories?.filter((c) => c.kind === g.kind).map((c) => (
                            <li key={c.id}>
                                <button onClick={() => setEditing(c)} className={clsx("w-full flex items-center gap-3 px-2 py-2 rounded-md hover:bg-elevated cursor-pointer text-left", c.archived && "opacity-50")}>
                                    <span className="grid place-items-center size-8 rounded-md" style={{ backgroundColor: `${c.color}22`, color: c.color }}><Icon name={c.icon} size={15} /></span>
                                    <span className="flex-1 text-sm truncate">{c.name}</span>
                                    {c.archived && <span className="text-[11px] text-foreground-subtle">Archived</span>}
                                    <Icon name="pencil" size={13} className="text-foreground-subtle" />
                                </button>
                            </li>
                        ))}
                    </ul>
                </Panel>
            ))}
            <CategoryModal category={editing === "new" ? null : editing} open={!!editing} onClose={() => setEditing(null)} />
        </div>
    )
}

function CategoryModal({ category, open, onClose }: { category: Category | null; open: boolean; onClose: () => void }) {
    const save = useSaveCategory()
    const del = useDeleteCategory()
    const [name, setName] = useState("")
    const [kind, setKind] = useState<CategoryKind>("expense")
    const [color, setColor] = useState(SWATCHES[0])
    const [icon, setIcon] = useState("tag")
    const [archived, setArchived] = useState(false)
    const [error, setError] = useState<string | null>(null)
    const [confirm, setConfirm] = useState(false)
    const [lastOpen, setLastOpen] = useState(false)
    if (open !== lastOpen) {
        setLastOpen(open)
        if (open) {
            setError(null); setName(category?.name ?? ""); setKind(category?.kind ?? "expense")
            setColor(category?.color ?? SWATCHES[0]); setIcon(category?.icon ?? "tag"); setArchived(category?.archived ?? false)
        }
    }

    async function submit() {
        if (!name.trim()) return setError("Give it a name.")
        try { await save.mutateAsync({ id: category?.id, name: name.trim(), kind, color, icon, archived }); onClose() }
        catch (e) { setError(friendlyError(e)) }
    }

    return (
        <>
            <Modal open={open && !confirm} onClose={onClose} title={category ? "Edit category" : "New category"}
                footer={<>
                    {category && <Button label="Delete" color="red" icon="trash-2" className="mr-auto" onClick={() => setConfirm(true)} />}
                    <Button label="Cancel" onClick={onClose} />
                    <Button label="Save" variant="filled" color="blue" loading={save.isPending} onClick={submit} />
                </>}>
                <div className="grid grid-cols-2 gap-4">
                    <Field label="Name"><Input value={name} onChange={(e) => setName(e.target.value)} maxLength={60} autoFocus /></Field>
                    <Field label="Type"><Select value={kind} onChange={(e) => setKind(e.target.value as CategoryKind)}><option value="expense">Spending</option><option value="income">Income</option></Select></Field>
                    <Field label="Color" className="col-span-2">
                        <div className="flex flex-wrap gap-1.5">
                            {SWATCHES.map((c) => (
                                <button key={c} type="button" onClick={() => setColor(c)} aria-label={c}
                                    className={clsx("size-7 rounded-full cursor-pointer", color === c && "ring-2 ring-offset-2 ring-offset-paper ring-foreground")} style={{ backgroundColor: c }} />
                            ))}
                        </div>
                    </Field>
                    <Field label="Icon" className="col-span-2">
                        <div className="grid grid-cols-10 gap-1">
                            {categoryIcons.map((i) => (
                                <button key={i} type="button" onClick={() => setIcon(i)} aria-label={i}
                                    className={clsx("grid place-items-center h-9 rounded-md cursor-pointer transition-colors", icon === i ? "bg-active ring-1 ring-border-strong" : "hover:bg-elevated text-foreground-muted")}
                                    style={icon === i ? { color } : undefined}>
                                    <Icon name={i} size={16} />
                                </button>
                            ))}
                        </div>
                    </Field>
                    {category && (
                        <label className="col-span-2 flex items-center gap-2 text-sm text-foreground-muted cursor-pointer">
                            <input type="checkbox" checked={archived} onChange={(e) => setArchived(e.target.checked)} className="accent-blue" />
                            Archived (hide from pickers)
                        </label>
                    )}
                    {error && <p className="col-span-2 text-sm text-red">{error}</p>}
                </div>
            </Modal>
            <ConfirmDialog open={confirm} danger title={`Delete “${category?.name}”?`} confirmLabel="Delete"
                busy={del.isPending} error={del.error ? friendlyError(del.error) : null}
                message="Entries in this category become Uncategorized, and any budgets for it are removed. To keep history tidy, consider archiving instead."
                onClose={() => setConfirm(false)}
                onConfirm={async () => { await del.mutateAsync(category!.id); setConfirm(false); onClose() }} />
        </>
    )
}

export default Categories
