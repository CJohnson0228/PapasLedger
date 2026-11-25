import { useState } from "react"
import { Navigate, NavLink, Outlet, useLocation } from "react-router"
import { clsx } from "clsx"
import Icon from "../../components/ui/Icon.tsx"
import Money from "../../components/ui/Money.tsx"
import Spinner from "../../components/ui/Spinner.tsx"
import AccountModal from "../../components/ledger/AccountModal.tsx"
import { ACCOUNT_ICON } from "../../lib/accountKinds.ts"
import { useAccounts, useRealtimeSync } from "../../lib/api.ts"
import { supabase } from "../../lib/supabase.ts"
import { displayName, useSession } from "../../state/session.ts"
import type { IconName } from "../../theme/icons.ts"

const NAV: { to: string; label: string; icon: IconName }[] = [
    { to: "/dashboard", label: "Dashboard", icon: "layout-dashboard" },
    { to: "/budgets", label: "Budgets", icon: "target" },
    { to: "/reports", label: "Reports", icon: "chart-column" },
    { to: "/categories", label: "Categories", icon: "tag" },
    { to: "/import", label: "Import backup", icon: "upload" },
    { to: "/settings", label: "Settings", icon: "settings" },
]

const TITLES: Record<string, string> = {
    "/dashboard": "Dashboard", "/budgets": "Budgets", "/reports": "Reports",
    "/categories": "Categories", "/import": "Import backup", "/settings": "Settings",
}

const navItem = ({ isActive }: { isActive: boolean }) => clsx(
    "flex items-center gap-3 h-9 px-3 rounded-md text-sm transition-colors",
    isActive ? "bg-active text-foreground" : "text-foreground-muted hover:text-foreground hover:bg-elevated")

// Signed-in chrome: sidebar (nav + accounts), top bar, routed content.
function AppShell() {
    const session = useSession()
    const location = useLocation()
    useRealtimeSync(session?.user.id)
    const { data: accounts } = useAccounts()
    const [addingAccount, setAddingAccount] = useState(false)
    const [navOpen, setNavOpen] = useState(false)

    if (session === undefined) return <div className="h-full grid place-items-center"><Spinner /></div>
    if (!session) return <Navigate to="/auth/login" replace state={{ from: location.pathname }} />

    const name = displayName(session.user)
    const title = TITLES[location.pathname] ?? (location.pathname.startsWith("/accounts") ? "Account" : "")
    const total = (accounts ?? []).filter((a) => !a.archived).reduce((s, a) => s + (a.current_balance ?? 0), 0)

    const sidebar = (
        <aside className="flex flex-col w-64 shrink-0 h-full bg-surface border-r border-border">
            <div className="flex items-center gap-2.5 h-16 px-5">
                <span className="grid place-items-center size-8 rounded-lg bg-blue text-foreground"><Icon name="book-open" size={17} /></span>
                <span className="font-title text-[15px] font-semibold tracking-wide">Papa's Ledger</span>
            </div>
            <nav className="px-3 space-y-0.5">
                <NavLink to={NAV[0].to} className={navItem} onClick={() => setNavOpen(false)}><Icon name={NAV[0].icon} size={17} />{NAV[0].label}</NavLink>
            </nav>
            <div className="mt-5 px-5 flex items-center justify-between text-[11px] uppercase tracking-wider text-foreground-subtle">
                Accounts
                <button onClick={() => setAddingAccount(true)} className="p-1 -mr-1 rounded hover:text-foreground hover:bg-elevated cursor-pointer" aria-label="Add account" title="Add account">
                    <Icon name="plus" size={14} />
                </button>
            </div>
            <nav className="px-3 mt-1 space-y-0.5 overflow-y-auto min-h-0 max-h-[40vh]">
                {(accounts ?? []).filter((a) => !a.archived).map((a) => (
                    <NavLink key={a.id} to={`/accounts/${a.id}`} className={navItem} onClick={() => setNavOpen(false)}>
                        <span style={{ color: a.color ?? undefined }}><Icon name={ACCOUNT_ICON[a.kind ?? "other"]} size={16} /></span>
                        <span className="flex-1 truncate">{a.name}</span>
                        <Money value={a.current_balance} className={clsx("text-xs", (a.current_balance ?? 0) < 0 ? "text-red" : "text-foreground-muted")} />
                    </NavLink>
                ))}
                {accounts?.length === 0 && (
                    <button onClick={() => setAddingAccount(true)} className="w-full text-left px-3 py-2 text-sm text-blue hover:underline cursor-pointer">+ Add your first account</button>
                )}
            </nav>
            {!!accounts?.length && (
                <div className="mx-5 mt-2 pt-2 border-t border-border flex justify-between text-xs text-foreground-muted">
                    <span>Total</span><Money value={total} className="text-foreground" />
                </div>
            )}
            <nav className="px-3 mt-6 space-y-0.5">
                {NAV.slice(1).map((n) => (
                    <NavLink key={n.to} to={n.to} className={navItem} onClick={() => setNavOpen(false)}><Icon name={n.icon} size={17} />{n.label}</NavLink>
                ))}
            </nav>
            <div className="mt-auto p-3">
                <div className="flex items-center gap-3 rounded-lg bg-card border-subtle px-3 py-2.5">
                    <span className="grid place-items-center size-8 rounded-full bg-gradient-to-br from-blue to-purple text-sm font-semibold uppercase">{name[0]}</span>
                    <div className="flex-1 min-w-0">
                        <div className="text-sm truncate">{name}</div>
                        <div className="text-[11px] text-foreground-subtle truncate">{session.user.email}</div>
                    </div>
                    <button onClick={() => supabase.auth.signOut()} className="p-1.5 rounded text-foreground-muted hover:text-foreground hover:bg-elevated cursor-pointer" title="Sign out" aria-label="Sign out">
                        <Icon name="log-out" size={15} />
                    </button>
                </div>
            </div>
        </aside>
    )

    return (
        <div className="flex h-full w-full overflow-hidden">
            <div className="hidden lg:block">{sidebar}</div>
            {navOpen && (
                <div className="fixed inset-0 z-40 lg:hidden flex" onClick={() => setNavOpen(false)}>
                    <div onClick={(e) => e.stopPropagation()}>{sidebar}</div>
                    <div className="flex-1 bg-black/60" />
                </div>
            )}
            <div className="flex-1 min-w-0 flex flex-col">
                <header className="flex items-center gap-3 h-16 px-4 lg:px-6 border-b border-border bg-background/80 backdrop-blur shrink-0">
                    <button className="lg:hidden p-2 rounded hover:bg-elevated cursor-pointer" onClick={() => setNavOpen(true)} aria-label="Open menu"><Icon name="menu" size={18} /></button>
                    <h1 className="text-lg font-semibold">{title}</h1>
                </header>
                <main className="flex-1 min-h-0 overflow-y-auto p-4 lg:p-6">
                    <Outlet />
                </main>
            </div>
            <AccountModal open={addingAccount} onClose={() => setAddingAccount(false)} />
        </div>
    )
}

export default AppShell
