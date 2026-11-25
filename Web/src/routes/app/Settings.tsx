import { useState } from "react"
import Panel from "../../components/ui/Panel.tsx"
import Button from "../../components/global/Button.tsx"
import { Field, Input, Select } from "../../components/ui/Field.tsx"
import { useProfile, useUpdateProfile } from "../../lib/api.ts"
import { supabase } from "../../lib/supabase.ts"
import { userTimezone } from "../../lib/format.ts"
import { friendlyError } from "../../lib/errors.ts"
import { useUser } from "../../state/session.ts"

const ZONES = (Intl as unknown as { supportedValuesOf?: (k: string) => string[] }).supportedValuesOf?.("timeZone") ?? [userTimezone()]

function Settings() {
    const user = useUser()
    const { data: profile } = useProfile()
    const update = useUpdateProfile()
    const [name, setName] = useState<string | null>(null)
    const [tz, setTz] = useState<string | null>(null)
    const [msg, setMsg] = useState<string | null>(null)
    const [pw, setPw] = useState("")
    const [pwMsg, setPwMsg] = useState<string | null>(null)

    const nameVal = name ?? profile?.display_name ?? ""
    const tzVal = tz ?? profile?.timezone ?? userTimezone()

    async function saveProfile() {
        setMsg(null)
        try {
            await update.mutateAsync({ id: user!.id, display_name: nameVal.trim() || null, timezone: tzVal })
            await supabase.auth.updateUser({ data: { display_name: nameVal.trim() } })
            setMsg("Saved.")
        } catch (e) { setMsg(friendlyError(e)) }
    }

    async function changePassword() {
        setPwMsg(null)
        if (pw.length < 8) return setPwMsg("Use at least 8 characters.")
        const { error } = await supabase.auth.updateUser({ password: pw })
        setPwMsg(error ? friendlyError(error) : "Password changed.")
        if (!error) setPw("")
    }

    return (
        <div className="grid gap-4 max-w-2xl">
            <Panel title="Profile" icon="user">
                <div className="grid gap-4">
                    <Field label="Email"><Input value={user?.email ?? ""} disabled /></Field>
                    <Field label="Display name"><Input value={nameVal} onChange={(e) => setName(e.target.value)} maxLength={80} /></Field>
                    <Field label="Time zone" hint="Used to read dates from old backup files.">
                        <Select value={tzVal} onChange={(e) => setTz(e.target.value)}>
                            {ZONES.map((z) => <option key={z} value={z}>{z.replace(/_/g, " ")}</option>)}
                        </Select>
                    </Field>
                    <div className="flex items-center gap-3 justify-end">
                        {msg && <span className="text-sm text-foreground-muted">{msg}</span>}
                        <Button label="Save" variant="filled" color="blue" loading={update.isPending} onClick={saveProfile} />
                    </div>
                </div>
            </Panel>
            <Panel title="Password" icon="key-round">
                <div className="flex items-end gap-3">
                    <Field label="New password" className="flex-1"><Input type="password" value={pw} onChange={(e) => setPw(e.target.value)} autoComplete="new-password" /></Field>
                    <Button label="Change password" variant="outlined" onClick={changePassword} />
                </div>
                {pwMsg && <p className="mt-2 text-sm text-foreground-muted">{pwMsg}</p>}
            </Panel>
            <Panel title="Session" icon="log-out">
                <div className="flex items-center justify-between">
                    <p className="text-sm text-foreground-muted">Your data lives in your Papa’s Ledger account and is the same on the desktop app and the web.</p>
                    <Button label="Sign out" icon="log-out" color="red" onClick={() => supabase.auth.signOut()} />
                </div>
            </Panel>
        </div>
    )
}

export default Settings
