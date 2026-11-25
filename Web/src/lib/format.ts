// ---- money ----

const usd = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' })
const usdCompact = new Intl.NumberFormat('en-US', {
    style: 'currency', currency: 'USD', notation: 'compact', maximumFractionDigits: 1,
})

export function money(n: number | null | undefined): string {
    return usd.format(n ?? 0)
}

export function moneyCompact(n: number | null | undefined): string {
    const v = n ?? 0
    return Math.abs(v) < 10_000 ? usd.format(v).replace(/\.00$/, '') : usdCompact.format(v)
}

export function percent(n: number | null | undefined, digits = 0): string {
    return `${(n ?? 0).toFixed(digits)}%`
}

// ---- dates ----
// All ledger dates are calendar dates ("YYYY-MM-DD", Postgres `date`), never
// instants. Keep them as strings and only build local Date objects for display,
// so no timezone shift can move an entry to a different day.

export type ISODate = string

export function parseISODate(d: ISODate): Date {
    const [y, m, day] = d.slice(0, 10).split('-').map(Number)
    return new Date(y, m - 1, day)
}

export function toISODate(d: Date): ISODate {
    const pad = (n: number) => String(n).padStart(2, '0')
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

export function today(): ISODate {
    return toISODate(new Date())
}

export function monthStart(d: ISODate): ISODate {
    return `${d.slice(0, 7)}-01`
}

export function monthEnd(d: ISODate): ISODate {
    const x = parseISODate(monthStart(d))
    return toISODate(new Date(x.getFullYear(), x.getMonth() + 1, 0))
}

export function addMonths(d: ISODate, n: number): ISODate {
    const x = parseISODate(d)
    return toISODate(new Date(x.getFullYear(), x.getMonth() + n, 1))
}

export function formatDate(d: ISODate | null | undefined): string {
    if (!d) return ''
    const x = parseISODate(d)
    return `${x.getMonth() + 1}/${x.getDate()}/${x.getFullYear()}`
}

const monthLong = new Intl.DateTimeFormat('en-US', { month: 'long', year: 'numeric' })
const monthShort = new Intl.DateTimeFormat('en-US', { month: 'short' })
const monthShortYear = new Intl.DateTimeFormat('en-US', { month: 'short', year: '2-digit' })
const dayShort = new Intl.DateTimeFormat('en-US', { month: 'short', day: 'numeric' })

export const formatMonthLong = (d: ISODate) => monthLong.format(parseISODate(d))
export const formatMonthShort = (d: ISODate) => monthShort.format(parseISODate(d))
export const formatMonthShortYear = (d: ISODate) => monthShortYear.format(parseISODate(d))
export const formatDayShort = (d: ISODate) => dayShort.format(parseISODate(d))

export const MONTH_NAMES = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December']

export function userTimezone(): string {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC'
}
