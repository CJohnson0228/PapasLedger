import { useEffect } from "react"
import { atom, useAtomValue, useSetAtom } from "jotai"
import type { Session } from "@supabase/supabase-js"
import { supabase } from "../lib/supabase.ts"

// undefined = still restoring the stored session; null = signed out.
export const sessionAtom = atom<Session | null | undefined>(undefined)
sessionAtom.debugLabel = "session"

export const userAtom = atom((get) => get(sessionAtom)?.user ?? null)
userAtom.debugLabel = "user"

export function useSession() {
    return useAtomValue(sessionAtom)
}

export function useUser() {
    return useAtomValue(userAtom)
}

// Mount once at the root: mirrors Supabase auth state into Jotai.
export function useSessionSync() {
    const setSession = useSetAtom(sessionAtom)
    useEffect(() => {
        supabase.auth.getSession().then(({ data }) => setSession(data.session))
        const { data } = supabase.auth.onAuthStateChange((_event, session) => setSession(session))
        return () => data.subscription.unsubscribe()
    }, [setSession])
}

export function displayName(user: { email?: string; user_metadata?: Record<string, unknown> } | null): string {
    const meta = user?.user_metadata ?? {}
    const name = (meta.display_name as string) || [meta.first_name, meta.last_name].filter(Boolean).join(" ")
    return name || user?.email?.split("@")[0] || "there"
}
