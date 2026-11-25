import { useMemo, useState } from "react"
import Panel from "../ui/Panel.tsx"
import Segmented from "../ui/Segmented.tsx"
import CashflowChart from "../charts/CashflowChart.tsx"
import { Legend } from "../charts/Legend.tsx"
import Spinner from "../ui/Spinner.tsx"
import { useCashflow, type Bucket } from "../../lib/api.ts"
import { addMonths, formatDayShort, formatMonthLong, formatMonthShort, money, moneyCompact, monthStart, today, toISODate, parseISODate } from "../../lib/format.ts"
import { chart } from "../../theme/tokens.ts"

type View = "week" | "month" | "year"

function windowFor(view: View) {
    const t = today()
    if (view === "week") {
        const d = parseISODate(t); d.setDate(d.getDate() - 7 * 11)
        return { from: toISODate(d), to: t, bucket: "week" as Bucket }
    }
    if (view === "month") return { from: addMonths(monthStart(t), -11), to: t, bucket: "month" as Bucket }
    return { from: `${Number(t.slice(0, 4)) - 5}-01-01`, to: t, bucket: "year" as Bucket }
}

// Income vs spending (the demo's "Cashflow Overview").
function CashflowCard({ accountIds, className }: { accountIds: string[] | null; className?: string }) {
    const [view, setView] = useState<View>("month")
    const { from, to, bucket } = windowFor(view)
    const { data, isLoading } = useCashflow(from, to, bucket, accountIds)

    const m = useMemo(() => {
        const rows = data ?? []
        const label = (d: string) => view === "week" ? formatDayShort(d) : view === "month" ? formatMonthShort(d) : d.slice(0, 4)
        const title = (d: string) => view === "week" ? `Week of ${formatDayShort(d)}` : view === "month" ? formatMonthLong(d) : d.slice(0, 4)
        return {
            labels: rows.map((r) => label(r.bucket)),
            titles: rows.map((r) => title(r.bucket)),
            inflow: rows.map((r) => r.inflow),
            outflow: rows.map((r) => r.outflow),
            totalIn: rows.reduce((s, r) => s + r.inflow, 0),
            totalOut: rows.reduce((s, r) => s + r.outflow, 0),
        }
    }, [data, view])

    return (
        <Panel title="Income vs spending" icon="chart-column" className={className}
            actions={<Segmented value={view} onChange={setView} options={[
                { value: "week", label: "Weekly" }, { value: "month", label: "Monthly" }, { value: "year", label: "Yearly" }]} />}>
            <div className="flex items-center justify-between gap-3 mb-2 flex-wrap">
                <div className="flex gap-5 text-sm">
                    <div><div className="text-[11px] text-foreground-subtle">In</div><div className="tabular font-medium">{money(m.totalIn)}</div></div>
                    <div><div className="text-[11px] text-foreground-subtle">Out</div><div className="tabular font-medium">{money(m.totalOut)}</div></div>
                    <div><div className="text-[11px] text-foreground-subtle">Net</div>
                        <div className={m.totalIn - m.totalOut >= 0 ? "tabular font-medium text-green" : "tabular font-medium text-red"}>{money(m.totalIn - m.totalOut)}</div></div>
                </div>
                <Legend items={[{ label: "Income", color: chart.inflow }, { label: "Spending", color: chart.outflow }]} />
            </div>
            {isLoading && !data ? <Spinner /> : (
                <CashflowChart labels={m.labels} tooltipTitles={m.titles} inflow={m.inflow} outflow={m.outflow} format={money} formatAxis={moneyCompact} />
            )}
        </Panel>
    )
}

export default CashflowCard
