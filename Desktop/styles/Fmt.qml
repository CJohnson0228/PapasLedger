pragma Singleton
import QtQuick

// Formatting + date helpers. Same rules as Web/src/lib/format.ts so both apps
// print identical numbers and dates. Ledger dates are calendar dates kept as
// "YYYY-MM-DD" strings, never instants, so no timezone can shift them.
QtObject {
    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July",
        "August", "September", "October", "November", "December"]
    readonly property var monthShortNames: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    // ---- money
    function money(n) {
        const v = Number(n || 0)
        const parts = Math.abs(v).toFixed(2).split(".")
        parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",")
        return (v < 0 ? "-$" : "$") + parts.join(".")
    }
    function moneySigned(n) { return (Number(n) > 0 ? "+" : "") + money(n) }
    function moneyCompact(n) {
        const v = Number(n || 0), a = Math.abs(v), s = v < 0 ? "-$" : "$"
        if (a < 10000) return money(v).replace(/\.00$/, "")
        if (a < 1e6) return s + (a / 1e3).toFixed(a < 1e5 ? 1 : 0).replace(/\.0$/, "") + "K"
        return s + (a / 1e6).toFixed(1).replace(/\.0$/, "") + "M"
    }
    function pct(n, digits) { return Number(n || 0).toFixed(digits || 0) + "%" }

    // ---- dates
    function pad(n) { return n < 10 ? "0" + n : "" + n }
    function toISO(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
    function parseISO(s) { const p = String(s).slice(0, 10).split("-"); return new Date(+p[0], +p[1] - 1, +p[2]) }
    function today() { return toISO(new Date()) }
    function monthStart(s) { return String(s).slice(0, 7) + "-01" }
    function monthEnd(s) { const d = parseISO(monthStart(s)); return toISO(new Date(d.getFullYear(), d.getMonth() + 1, 0)) }
    function addMonths(s, n) { const d = parseISO(s); return toISO(new Date(d.getFullYear(), d.getMonth() + n, 1)) }
    function addDays(s, n) { const d = parseISO(s); d.setDate(d.getDate() + n); return toISO(d) }
    function date(s) { if (!s) return ""; const d = parseISO(s); return (d.getMonth() + 1) + "/" + d.getDate() + "/" + d.getFullYear() }
    function monthLong(s) { const d = parseISO(s); return monthNames[d.getMonth()] + " " + d.getFullYear() }
    function monthShort(s) { return monthShortNames[parseISO(s).getMonth()] }
    function monthShortYear(s) { const d = parseISO(s); return monthShortNames[d.getMonth()] + " '" + String(d.getFullYear()).slice(2) }
    function dayShort(s) { const d = parseISO(s); return monthShortNames[d.getMonth()] + " " + d.getDate() }
    // Accepts M/D/YYYY, M-D-YYYY or YYYY-MM-DD; returns ISO or "" if invalid.
    function parseUserDate(text) {
        const t = String(text).trim()
        let m = t.match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/)
        let y, mo, d
        if (m) { y = +m[1]; mo = +m[2]; d = +m[3] }
        else {
            m = t.match(/^(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{2,4})$/)
            if (!m) return ""
            mo = +m[1]; d = +m[2]; y = +m[3]; if (y < 100) y += 2000
        }
        const dt = new Date(y, mo - 1, d)
        return dt.getFullYear() === y && dt.getMonth() === mo - 1 && dt.getDate() === d ? toISO(dt) : ""
    }

    // ---- charts: "nice" axis ticks (1/2/2.5/5 x 10^n) covering [lo, hi]
    function niceTicks(lo, hi, count) {
        if (lo === hi) { hi = lo + 1; lo = Math.min(0, lo) }
        const raw = (hi - lo) / count
        const mag = Math.pow(10, Math.floor(Math.log10(raw)))
        const step = [1, 2, 2.5, 5, 10].map(m => m * mag).find(s => s >= raw) || raw
        const out = []
        for (let v = Math.floor(lo / step) * step; v <= Math.ceil(hi / step) * step + step / 2; v += step) out.push(Math.round(v * 100) / 100)
        return out
    }

    // ---- PostgREST helpers
    function enc(v) { return encodeURIComponent(v) }
    function inList(ids) { return "in.(" + ids.join(",") + ")" }
}
