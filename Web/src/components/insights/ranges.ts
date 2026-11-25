import { addMonths, monthStart, today, type ISODate } from "../../lib/format.ts"
import type { Account, Bucket } from "../../lib/api.ts"

export type RangeKey = "3m" | "6m" | "1y" | "all"

export const RANGE_OPTIONS: { value: RangeKey; label: string }[] = [
    { value: "3m", label: "3M" },
    { value: "6m", label: "6M" },
    { value: "1y", label: "1Y" },
    { value: "all", label: "All" },
]

// Resolve a range key to concrete dates. "All" starts at the earliest opening
// date among the accounts in scope.
export function resolveRange(key: RangeKey, accounts: Account[] | undefined): { from: ISODate; to: ISODate; bucket: Bucket } {
    const to = today()
    switch (key) {
        case "3m": return { from: addMonths(monthStart(to), -2), to, bucket: "week" }
        case "6m": return { from: addMonths(monthStart(to), -5), to, bucket: "month" }
        case "1y": return { from: addMonths(monthStart(to), -11), to, bucket: "month" }
        case "all": {
            const first = (accounts ?? []).map((a) => a.opening_date).filter(Boolean).sort()[0] as string | undefined
            const from = monthStart(first ?? addMonths(to, -11))
            const months = (Number(to.slice(0, 4)) - Number(from.slice(0, 4))) * 12 + Number(to.slice(5, 7)) - Number(from.slice(5, 7))
            return { from, to, bucket: months > 48 ? "year" : "month" }
        }
    }
}
