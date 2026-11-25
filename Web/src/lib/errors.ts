// Turn Supabase/Postgres errors into something Papa can read.
export function friendlyError(e: unknown): string {
    const err = e as { message?: string; code?: string } | null
    const msg = err?.message ?? String(e)
    if (err?.code === '23505') {
        if (/accounts_user_name_key/.test(msg)) return 'You already have an account with that name.'
        if (/categories_user_name_key/.test(msg)) return 'You already have a category with that name.'
        if (/budgets/.test(msg)) return 'That category already has a budget here.'
    }
    if (/Invalid login credentials/i.test(msg)) return 'That email and password don’t match.'
    if (/Failed to fetch|NetworkError/i.test(msg)) return 'Can’t reach the server. Check your connection and try again.'
    return msg
}
