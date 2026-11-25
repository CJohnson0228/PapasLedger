import { useMemo, useState } from "react"
import Panel from "../ui/Panel.tsx"
import Segmented from "../ui/Segmented.tsx"
import LineChart, { type LineSeries } from "../charts/LineChart.tsx"
import { Legend } from "../charts/Legend.tsx"
import Spinner from "../ui/Spinner.tsx"
import { useAccounts, useBalanceHistory } from "../../lib/api.ts"
import { formatDayShort, formatMonthLong, formatMonthShort, formatMonthShortYear, money, moneyCompact } from "../../lib/format.ts"
import { chart, chartPalette } from "../../theme/tokens.ts"
import { RANGE_OPTIONS, resolveRange, type RangeKey } from "./ranges.ts"

// Balance over time. Single account: one line. All accounts: net worth, or one
// line per account (palette in fixed order; >8 accounts fold into "Other").
function BalanceCard({ accountIds, title = "Balance over time", className }: {
    accountIds: string[] | null; title?: string; className?: string
}) {
    const { data: accounts } = useAccounts()
    const [range, setRange] = useState<RangeKey>("1y")
    const [mode, setMode] = useState<"total" | "accounts">("total")
    const scoped = useMemo(() => accounts?.filter((a) => !accountIds || accountIds.includes(a.id)), [accounts, accountIds])
    const { from, to, bucket } = resolveRange(range, scoped)
    const { data, isLoading } = useBalanceHistory(from, to, bucket, accountIds)
    const multi = !accountIds || accountIds.length > 1

    const { labels, titles, series, latest, change } = useMemo(() => {
        const buckets = [...new Set((data ?? []).map((r) => r.bucket))].sort()
        const fmt = bucket === "week" || bucket === "day" ? formatDayShort : bucket === "year" ? (d: string) => d.slice(0, 4) : buckets.length > 12 ? formatMonthShortYear : formatMonthShort
        const titleFmt = bucket === "month" ? formatMonthLong : bucket === "year" ? (d: string) => d.slice(0, 4) : (d: string) => `Week of ${formatDayShort(d)}`
        const byKey = new Map((data ?? []).map((r) => [`${r.bucket}|${r.account_id}`, r.balance]))
        const total = buckets.map((b) => {
            const vals = (scoped ?? []).map((a) => byKey.get(`${b}|${a.id}`)).filter((v): v is number => v != null)
            return vals.length ? vals.reduce((s, v) => s + v, 0) : null
        })
        let series: LineSeries[]
        if (multi && mode === "accounts") {
            const list = scoped ?? []
            const shown = list.length > 8 ? list.slice(0, 7) : list
            series = shown.map((a, i) => ({
                id: a.id, label: a.name, color: chartPalette[i],
                values: buckets.map((b) => byKey.get(`${b}|${a.id}`) ?? null),
            }))
            if (list.length > 8) {
                const rest = list.slice(7)
                series.push({
                    id: "other", label: `Other (${rest.length})`, color: chart.other,
                    values: buckets.map((b) => rest.reduce<number | null>((s, a) => {
                        const v = byKey.get(`${b}|${a.id}`); return v == null ? s : (s ?? 0) + v
                    }, null)),
                })
            }
        } else {
            series = [{ id: "total", label: multi ? "Net worth" : "Balance", color: chart.balance, values: total }]
        }
        const nonNull = total.filter((v): v is number => v != null)
        const latest = nonNull.at(-1) ?? 0
        const startVal = nonNull[0] ?? 0
        return { labels: buckets.map(fmt), titles: buckets.map(titleFmt), series, latest, change: latest - startVal }
    }, [data, scoped, bucket, multi, mode])

    return (
        <Panel title={title} icon="trending-up" className={className}
            actions={<>
                {multi && <Segmented value={mode} onChange={setMode} options={[{ value: "total", label: "Total" }, { value: "accounts", label: "By account" }]} />}
                <Segmented value={range} onChange={setRange} options={RANGE_OPTIONS} />
            </>}>
            <div className="flex items-baseline gap-3 mb-2">
                <span className="text-2xl font-semibold tabular">{money(latest)}</span>
                <span className={change >= 0 ? "text-green text-sm tabular" : "text-red text-sm tabular"}>
                    {change >= 0 ? "▲" : "▼"} {money(Math.abs(change))}
                </span>
                <span className="text-xs text-foreground-subtle">over this range</span>
            </div>
            {isLoading && !data ? <Spinner /> : (
                <>
                    <LineChart labels={labels} tooltipTitles={titles} series={series} area={series.length === 1}
                        format={money} formatAxis={moneyCompact} />
                    {series.length > 1 && <div className="mt-2"><Legend items={series.map((s) => ({ label: s.label, color: s.color }))} /></div>}
                </>
            )}
        </Panel>
    )
}

export default BalanceCard
