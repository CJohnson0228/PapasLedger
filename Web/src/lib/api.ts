// Data access for the whole app. Every number shown comes from a table, view
// or reporting RPC defined in supabase/migrations — the Desktop app calls the
// exact same endpoints, so both always agree.

import { useEffect } from "react"
import { useMutation, useQuery, useQueryClient, keepPreviousData, type QueryClient } from "@tanstack/react-query"
import { supabase } from "./supabase.ts"
import type { Database, Json } from "./database.types.ts"
import { monthEnd, monthStart, userTimezone, type ISODate } from "./format.ts"

type Tables = Database["public"]["Tables"]
type Views = Database["public"]["Views"]
type Fns = Database["public"]["Functions"]

export type Account = Views["account_summaries"]["Row"] & { id: string; name: string }
export type AccountInsert = Tables["accounts"]["Insert"]
export type AccountUpdate = Tables["accounts"]["Update"]
export type Category = Tables["categories"]["Row"]
export type CategoryKind = Database["public"]["Enums"]["category_kind"]
export type LedgerEntry = Views["ledger_entries"]["Row"] & { id: string; amount: number; occurred_on: string }
export type TransactionInsert = Tables["transactions"]["Insert"]
export type TransactionUpdate = Tables["transactions"]["Update"]
export type Note = Tables["reconciliation_notes"]["Row"]
export type Budget = Tables["budgets"]["Row"]
export type BudgetStatus = Fns["report_budget_status"]["Returns"][number]
export type CashflowPoint = Fns["report_cashflow"]["Returns"][number]
export type BalancePoint = Fns["report_balance_history"]["Returns"][number]
export type CategoryTotal = Fns["report_category_totals"]["Returns"][number]
export type PayeeSuggestion = Fns["payee_suggestions"]["Returns"][number]
export type LegacyImport = Tables["legacy_imports"]["Row"]
export type Bucket = "day" | "week" | "month" | "year"

// ---- helpers ----

function unwrap<T>({ data, error }: { data: T | null; error: unknown }): T {
    if (error) throw error
    return data as T
}

function unwrapId({ data, error }: { data: { id: string } | null; error: unknown }): string {
    if (error) throw error
    return data!.id
}

export const keys = {
    all: ["pl"] as const,
    accounts: () => [...keys.all, "accounts"] as const,
    categories: () => [...keys.all, "categories"] as const,
    ledger: (accountId: string, month: ISODate | "all") => [...keys.all, "ledger", accountId, month] as const,
    ledgerMonths: (accountId: string) => [...keys.all, "ledger-months", accountId] as const,
    recent: (limit: number) => [...keys.all, "recent", limit] as const,
    notes: (accountId: string) => [...keys.all, "notes", accountId] as const,
    budgets: () => [...keys.all, "budgets"] as const,
    report: (...parts: unknown[]) => [...keys.all, "report", ...parts] as const,
    payees: (q: string) => [...keys.all, "payees", q] as const,
    imports: () => [...keys.all, "imports"] as const,
    profile: () => [...keys.all, "profile"] as const,
}

// Data changes anywhere invalidate everything under "pl". The dataset is small
// (one household), so blanket invalidation is simpler and never stale.
const invalidateAll = (qc: QueryClient) => qc.invalidateQueries({ queryKey: keys.all })

// ---- realtime: changes from Desktop / another tab show up live ----

export function useRealtimeSync(userId: string | undefined) {
    const qc = useQueryClient()
    useEffect(() => {
        if (!userId) return
        let timer: ReturnType<typeof setTimeout> | undefined
        const bump = () => {
            clearTimeout(timer)
            timer = setTimeout(() => invalidateAll(qc), 250)
        }
        const channel = supabase.channel(`pl-sync-${userId}`)
        for (const table of ["accounts", "transactions", "categories", "budgets", "reconciliation_notes"]) {
            channel.on("postgres_changes", { event: "*", schema: "public", table, filter: `user_id=eq.${userId}` }, bump)
        }
        channel.subscribe()
        return () => {
            clearTimeout(timer)
            supabase.removeChannel(channel)
        }
    }, [userId, qc])
}

// ---- profile ----

export function useProfile() {
    return useQuery({
        queryKey: keys.profile(),
        queryFn: async () => {
            const { data, error } = await supabase.from("profiles").select("*").maybeSingle()
            if (error) throw error
            return data as Tables["profiles"]["Row"] | null
        },
    })
}

export function useUpdateProfile() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (p: { id: string; display_name?: string | null; timezone?: string }) => {
            const { id, ...rest } = p
            unwrap(await supabase.from("profiles").update(rest).eq("id", id))
        },
        onSuccess: () => invalidateAll(qc),
    })
}

// ---- accounts ----

export function useAccounts() {
    return useQuery({
        queryKey: keys.accounts(),
        queryFn: async () =>
            unwrap(await supabase.from("account_summaries").select("*").order("sort_order").order("name")) as Account[],
    })
}

export function useAccount(id: string | undefined) {
    const q = useAccounts()
    return { ...q, data: q.data?.find((a) => a.id === id) }
}

export function useSaveAccount() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (a: AccountInsert & { id?: string }) => {
            if (a.id) {
                const { id, ...rest } = a
                return unwrapId(await supabase.from("accounts").update(rest).eq("id", id).select("id").single())
            }
            return unwrapId(await supabase.from("accounts").insert(a).select("id").single())
        },
        onSuccess: () => invalidateAll(qc),
    })
}

export function useDeleteAccount() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (id: string) => unwrap(await supabase.from("accounts").delete().eq("id", id)),
        onSuccess: () => invalidateAll(qc),
    })
}

// ---- categories ----

export function useCategories() {
    return useQuery({
        queryKey: keys.categories(),
        queryFn: async () =>
            unwrap(await supabase.from("categories").select("*").order("sort_order").order("name")),
    })
}

export function useSaveCategory() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (c: Tables["categories"]["Insert"]) => {
            if (c.id) {
                const { id, ...rest } = c
                return unwrap(await supabase.from("categories").update(rest).eq("id", id))
            }
            return unwrap(await supabase.from("categories").insert(c))
        },
        onSuccess: () => invalidateAll(qc),
    })
}

export function useDeleteCategory() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (id: string) => unwrap(await supabase.from("categories").delete().eq("id", id)),
        onSuccess: () => invalidateAll(qc),
    })
}

// ---- ledger ----

export function useLedgerMonths(accountId: string | undefined) {
    return useQuery({
        queryKey: keys.ledgerMonths(accountId ?? ""),
        enabled: !!accountId,
        queryFn: async () => unwrap(await supabase.rpc("ledger_months", { p_account_id: accountId! })),
    })
}

export function useLedger(accountId: string | undefined, month: ISODate | null) {
    return useQuery({
        queryKey: keys.ledger(accountId ?? "", month ?? "all"),
        enabled: !!accountId && !!month,
        placeholderData: keepPreviousData,
        queryFn: async () =>
            unwrap(
                await supabase
                    .from("ledger_entries")
                    .select("*")
                    .eq("account_id", accountId!)
                    .gte("occurred_on", monthStart(month!))
                    .lte("occurred_on", monthEnd(month!))
                    .order("position"),
            ) as LedgerEntry[],
    })
}

export function useRecentTransactions(limit = 6) {
    return useQuery({
        queryKey: keys.recent(limit),
        queryFn: async () =>
            unwrap(
                await supabase
                    .from("ledger_entries")
                    .select("*")
                    .eq("is_opening_balance", false)
                    .order("occurred_on", { ascending: false })
                    .order("created_at", { ascending: false })
                    .limit(limit),
            ) as LedgerEntry[],
    })
}

export function useSaveTransaction() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (t: TransactionInsert) => {
            if (t.id) {
                const { id, ...rest } = t
                return unwrap(await supabase.from("transactions").update(rest).eq("id", id))
            }
            return unwrap(await supabase.from("transactions").insert(t))
        },
        onSuccess: () => invalidateAll(qc),
    })
}

export function useDeleteTransaction() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (id: string) => unwrap(await supabase.from("transactions").delete().eq("id", id)),
        onSuccess: () => invalidateAll(qc),
    })
}

// Optimistic so the checkbox feels instant, like the old app.
export function useToggleReconciled() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async ({ id, reconciled }: { id: string; reconciled: boolean }) =>
            unwrap(await supabase.from("transactions").update({ reconciled }).eq("id", id)),
        onMutate: async ({ id, reconciled }) => {
            await qc.cancelQueries({ queryKey: [...keys.all, "ledger"] })
            const snapshots = qc.getQueriesData<LedgerEntry[]>({ queryKey: [...keys.all, "ledger"] })
            for (const [key, rows] of snapshots) {
                if (rows) qc.setQueryData(key, rows.map((r) => (r.id === id ? { ...r, reconciled } : r)))
            }
            return { snapshots }
        },
        onError: (_e, _v, ctx) => ctx?.snapshots.forEach(([key, rows]) => qc.setQueryData(key, rows)),
        onSettled: () => invalidateAll(qc),
    })
}

export function usePayeeSuggestions(query: string, enabled: boolean) {
    return useQuery({
        queryKey: keys.payees(query),
        enabled,
        staleTime: 30_000,
        queryFn: async () => unwrap(await supabase.rpc("payee_suggestions", { p_query: query, p_limit: 8 })),
    })
}

// ---- register notes ----

export function useNotes(accountId: string | undefined) {
    return useQuery({
        queryKey: keys.notes(accountId ?? ""),
        enabled: !!accountId,
        queryFn: async () =>
            unwrap(
                await supabase
                    .from("reconciliation_notes")
                    .select("*")
                    .eq("account_id", accountId!)
                    .order("noted_on", { ascending: false })
                    .order("created_at", { ascending: false }),
            ),
    })
}

export function useAddNote() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (n: Tables["reconciliation_notes"]["Insert"]) =>
            unwrap(await supabase.from("reconciliation_notes").insert(n)),
        onSuccess: () => invalidateAll(qc),
    })
}

export function useDeleteNote() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (id: string) => unwrap(await supabase.from("reconciliation_notes").delete().eq("id", id)),
        onSuccess: () => invalidateAll(qc),
    })
}

// ---- budgets ----

export function useBudgets() {
    return useQuery({
        queryKey: keys.budgets(),
        queryFn: async () => unwrap(await supabase.from("budgets").select("*")),
    })
}

export function useBudgetStatus(month: ISODate, accountId: string | null) {
    return useQuery({
        queryKey: keys.report("budget", month, accountId),
        placeholderData: keepPreviousData,
        queryFn: async () =>
            unwrap(
                await supabase.rpc("report_budget_status", {
                    p_month: monthStart(month),
                    ...(accountId ? { p_account_id: accountId } : {}),
                }),
            ),
    })
}

export function useSaveBudget() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (b: { id?: string; category_id: string; account_id: string | null; amount: number }) => {
            if (b.id) return unwrap(await supabase.from("budgets").update({ amount: b.amount }).eq("id", b.id))
            return unwrap(await supabase.from("budgets").insert(b))
        },
        onSuccess: () => invalidateAll(qc),
    })
}

export function useDeleteBudget() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (id: string) => unwrap(await supabase.from("budgets").delete().eq("id", id)),
        onSuccess: () => invalidateAll(qc),
    })
}

// ---- reports ----

const ids = (accountIds: string[] | null) => (accountIds ? { p_account_ids: accountIds } : {})

export function useBalanceHistory(from: ISODate, to: ISODate, bucket: Bucket, accountIds: string[] | null) {
    return useQuery({
        queryKey: keys.report("balance", from, to, bucket, accountIds),
        placeholderData: keepPreviousData,
        queryFn: async () =>
            unwrap(await supabase.rpc("report_balance_history", { p_from: from, p_to: to, p_bucket: bucket, ...ids(accountIds) })),
    })
}

export function useCashflow(from: ISODate, to: ISODate, bucket: Bucket, accountIds: string[] | null) {
    return useQuery({
        queryKey: keys.report("cashflow", from, to, bucket, accountIds),
        placeholderData: keepPreviousData,
        queryFn: async () =>
            unwrap(await supabase.rpc("report_cashflow", { p_from: from, p_to: to, p_bucket: bucket, ...ids(accountIds) })),
    })
}

export function useCategoryTotals(from: ISODate, to: ISODate, accountIds: string[] | null) {
    return useQuery({
        queryKey: keys.report("categories", from, to, accountIds),
        placeholderData: keepPreviousData,
        queryFn: async () =>
            unwrap(await supabase.rpc("report_category_totals", { p_from: from, p_to: to, ...ids(accountIds) })),
    })
}

// ---- legacy import ----

export interface ImportSummary {
    dry_run: boolean
    file_name: string | null
    timezone: string
    import_id?: string
    accounts: {
        name: string; original_name: string; legacy_id: string | null
        opening_balance: number; opening_date: string
        transactions: number; notes: number; skipped: number; unreconciled: number
        first_date: string | null; last_date: string | null
        ending_balance: number; file_balance: number | null
    }[]
    new_categories: string[]
    warnings: { account: string; message: string }[]
    totals: { accounts: number; transactions: number; notes: number; ending_balance: number }
}

export async function runLegacyImport(payload: Json, fileName: string, dryRun: boolean): Promise<ImportSummary> {
    const res = await supabase.rpc("import_legacy_backup", {
        p_payload: payload,
        p_file_name: fileName,
        p_timezone: userTimezone(),
        p_dry_run: dryRun,
    })
    return unwrap(res) as unknown as ImportSummary
}

export function useImports() {
    return useQuery({
        queryKey: keys.imports(),
        queryFn: async () =>
            unwrap(
                await supabase
                    .from("legacy_imports")
                    .select("id, file_name, summary, imported_at, account_ids")
                    .order("imported_at", { ascending: false }),
            ),
    })
}

export function useCommitImport() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: ({ payload, fileName }: { payload: Json; fileName: string }) => runLegacyImport(payload, fileName, false),
        onSuccess: () => invalidateAll(qc),
    })
}

export function useUndoImport() {
    const qc = useQueryClient()
    return useMutation({
        mutationFn: async (id: string) => unwrap(await supabase.rpc("undo_legacy_import", { p_import_id: id })),
        onSuccess: () => invalidateAll(qc),
    })
}
