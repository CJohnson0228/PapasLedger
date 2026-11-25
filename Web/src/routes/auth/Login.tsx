import { useState } from "react"
import TextInput from "../../components/global/TextInput.tsx";
import Button from "../../components/global/Button.tsx";
import { supabase } from "../../lib/supabase.ts"
import { friendlyError } from "../../lib/errors.ts"
import { useAuthExit } from "./useAuthExit.ts"

function Login() {
    const exit = useAuthExit()
    const [email, setEmail] = useState("")
    const [password, setPassword] = useState("")
    const [error, setError] = useState<string | null>(null)
    const [busy, setBusy] = useState(false)

    async function submit(e: React.FormEvent) {
        e.preventDefault()
        setError(null)
        setBusy(true)
        const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password })
        setBusy(false)
        if (error) return setError(friendlyError(error))
        exit()
    }

    return (
        <form onSubmit={submit} className="flex flex-col">
            <TextInput label="email" email={true} value={email} onChange={setEmail} autoComplete="email" required/>
            <TextInput label="password" password={true} value={password} onChange={setPassword} autoComplete="current-password" required/>
            {error && <p className="mx-5 text-sm text-red">{error}</p>}
            <div className="flex justify-center mt-2">
                <Button label={"Login"} variant={"filled"} color={"blue"} type="submit" loading={busy}/>
            </div>
        </form>
    )
}

export default Login;
