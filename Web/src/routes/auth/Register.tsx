import { useState } from "react"
import TextInput from "../../components/global/TextInput.tsx";
import Button from "../../components/global/Button.tsx";
import { supabase } from "../../lib/supabase.ts"
import { friendlyError } from "../../lib/errors.ts"
import { userTimezone } from "../../lib/format.ts"
import { useAuthExit } from "./useAuthExit.ts"

function Register() {
    const exit = useAuthExit()
    const [first, setFirst] = useState("")
    const [last, setLast] = useState("")
    const [email, setEmail] = useState("")
    const [password, setPassword] = useState("")
    const [confirm, setConfirm] = useState("")
    const [error, setError] = useState<string | null>(null)
    const [info, setInfo] = useState<string | null>(null)
    const [busy, setBusy] = useState(false)

    async function submit(e: React.FormEvent) {
        e.preventDefault()
        setError(null)
        if (password.length < 8) return setError("Use a password with at least 8 characters.")
        if (password !== confirm) return setError("The passwords don’t match.")
        setBusy(true)
        const { data, error } = await supabase.auth.signUp({
            email: email.trim(),
            password,
            options: { data: { first_name: first.trim(), last_name: last.trim(), display_name: [first.trim(), last.trim()].filter(Boolean).join(" ") } },
        })
        if (error) { setBusy(false); return setError(friendlyError(error)) }
        if (!data.session) {
            setBusy(false)
            return setInfo("Check your email to confirm your account, then sign in.")
        }
        await supabase.from("profiles").update({ timezone: userTimezone() }).eq("id", data.session.user.id)
        exit()
    }

    return (
        <form onSubmit={submit} className="flex flex-col">
            <div className="grid grid-cols-2">
                <TextInput label="First Name" value={first} onChange={setFirst} autoComplete="given-name"/>
                <TextInput label="Last Name" value={last} onChange={setLast} autoComplete="family-name"/>
            </div>
            <TextInput label="email" email={true} value={email} onChange={setEmail} autoComplete="email" required/>
            <TextInput label="password" password={true} value={password} onChange={setPassword} autoComplete="new-password" required/>
            <TextInput label="confirm password" password={true} value={confirm} onChange={setConfirm} autoComplete="new-password" required/>
            {error && <p className="mx-5 text-sm text-red">{error}</p>}
            {info && <p className="mx-5 text-sm text-green">{info}</p>}
            <div className="flex justify-center mt-2">
                <Button label={"Register"} variant={"filled"} color={"blue"} type="submit" loading={busy}/>
            </div>
        </form>
    )
}

export default Register;
