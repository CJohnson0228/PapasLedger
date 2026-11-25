import { clsx } from "clsx"
import { motion, useReducedMotion } from "motion/react"

// ---- types ----

interface LedgerScrollProps {
    // When true, the overlay animates to fully opaque instead of its resting
    // 0.6, for the splash's exit sequence (rows keep scrolling underneath,
    // just hidden).
    exiting?: boolean
}

// ---- constants ----

// Placeholder rows mimicking the app's real 2-line checkbook-register entry:
// row 1 is date / check# / reconciled / payee / debit / credit / amount,
// row 2 is category / memo (under payee, spanning the debit+credit columns)
// / running balance. Deposits leave check# and category blank, matching how
// the real entry form only collects a category for expenses.
// TODO: swap for generated/varied rows once real data or a real design exists.
const BASE_ROWS = [
    { date: "03/02", checkNum: "", reconciled: true, payee: "Grocery Mart", debit: "84.21", credit: "", amount: "-84.21", category: "Food", memo: "Weekly groceries", balance: "2,415.79" },
    { date: "03/04", checkNum: "", reconciled: true, payee: "Paycheck", debit: "", credit: "1,250.00", amount: "1,250.00", category: "", memo: "Biweekly pay", balance: "3,665.79" },
    { date: "03/06", checkNum: "1042", reconciled: true, payee: "Electric Co.", debit: "112.40", credit: "", amount: "-112.40", category: "Utilities", memo: "March bill", balance: "3,553.39" },
    { date: "03/09", checkNum: "", reconciled: true, payee: "Gas Station", debit: "38.75", credit: "", amount: "-38.75", category: "Transportation", memo: "Fill up", balance: "3,514.64" },
    { date: "03/11", checkNum: "1043", reconciled: true, payee: "Rent", debit: "950.00", credit: "", amount: "-950.00", category: "Rent", memo: "April rent", balance: "2,564.64" },
    { date: "03/13", checkNum: "", reconciled: false, payee: "Pharmacy", debit: "22.14", credit: "", amount: "-22.14", category: "Medical/Healthcare", memo: "Prescription", balance: "2,542.50" },
    { date: "03/15", checkNum: "", reconciled: false, payee: "Hardware Store", debit: "64.99", credit: "", amount: "-64.99", category: "Personal Spending", memo: "Tools", balance: "2,477.51" },
    { date: "03/18", checkNum: "1044", reconciled: false, payee: "Insurance Co.", debit: "145.00", credit: "", amount: "-145.00", category: "Insurance", memo: "Auto premium", balance: "2,332.51" },
    { date: "03/21", checkNum: "", reconciled: false, payee: "Diner", debit: "18.40", credit: "", amount: "-18.40", category: "Food", memo: "Lunch", balance: "2,314.11" },
    { date: "03/24", checkNum: "", reconciled: false, payee: "Savings Transfer", debit: "200.00", credit: "", amount: "-200.00", category: "Savings", memo: "Monthly transfer", balance: "2,114.11" },
    { date: "03/27", checkNum: "", reconciled: false, payee: "Streaming Service", debit: "15.99", credit: "", amount: "-15.99", category: "Entertainment", memo: "Subscription", balance: "2,098.12" },
    { date: "03/29", checkNum: "", reconciled: false, payee: "Paycheck", debit: "", credit: "1,250.00", amount: "1,250.00", category: "", memo: "Biweekly pay", balance: "3,348.12" },
]

// date | check# | reconciled | payee (row1) / category (row2) | debit | credit | amount (row1) / balance (row2)
// Needs ~560px just for its fixed columns + gaps + padding, so it's sm:+ only.
const GRID_COLS = "grid-cols-[4rem_3rem_2rem_1fr_5rem_5rem_6rem]"

// Below sm, there's no room for check#/reconciled/debit/credit -- collapse to
// date | payee | amount (row1) and blank | memo | balance (row2).
const GRID_COLS_COMPACT = "grid-cols-[3.25rem_1fr_4.5rem]"

// ~56px per 2-line entry (2 sub-rows x (text-sm 20px line-height + py-1 8px
// padding)) -- keep this in sync with the row JSX below, it's only used to
// pick a scroll duration that reads as a calm, constant-speed drift.
const ENTRY_HEIGHT_PX = 56
const SCROLL_SPEED_PX_PER_SEC = 18

// Tile the base list so one copy comfortably exceeds even a tall (e.g.
// ultrawide/4K) viewport, or the seam where it loops is both visible as
// empty space and comes back around far too quickly to read as "infinite."
const ROWS = Array.from({ length: 6 }, () => BASE_ROWS).flat()
const LOOP_DURATION = (ROWS.length * ENTRY_HEIGHT_PX) / SCROLL_SPEED_PX_PER_SEC

// ---- components ----

function LedgerRow({ date, checkNum, reconciled, payee, debit, credit, amount, category, memo, balance }: (typeof ROWS)[number]) {
    const negative = amount.startsWith("-")
    return (
        <div className="font-sans text-xs md:text-sm whitespace-nowrap text-foreground-muted/40">
            {/* Below sm: compact 3-column read. */}
            <div className={clsx("grid gap-3 px-4 py-1 sm:hidden", GRID_COLS_COMPACT)}>
                <span>{date}</span>
                <span className="truncate">{payee}</span>
                <span className={clsx("text-right", negative ? "text-red/60" : "text-green/60")}>{amount}</span>
            </div>
            <div className={clsx("grid gap-3 px-4 py-1 bg-white/5 sm:hidden", GRID_COLS_COMPACT)}>
                <span />
                <span className="truncate italic">{memo}</span>
                <span className="text-right text-foreground/40">{balance}</span>
            </div>

            {/* sm and up: full 7-column register detail. */}
            <div className={clsx("hidden sm:grid gap-4 px-8 py-1", GRID_COLS)}>
                <span>{date}</span>
                <span>{checkNum}</span>
                <span className="text-green/50">{reconciled ? "✓" : ""}</span>
                <span className="truncate">{payee}</span>
                <span className="text-right">{debit}</span>
                <span className="text-right">{credit}</span>
                <span className={clsx("text-right", negative ? "text-red/60" : "text-green/60")}>{amount}</span>
            </div>
            <div className={clsx("hidden sm:grid gap-4 px-8 py-1 bg-white/5", GRID_COLS)}>
                <span />
                <span />
                <span />
                <span className="truncate italic">{category}</span>
                <span className="col-span-2 truncate italic">{memo}</span>
                <span className="text-right text-foreground/40">{balance}</span>
            </div>
        </div>
    )
}

// Two stacked copies of the same row list, scrolled up by exactly one copy's
// height on a seamless loop -- the classic infinite-marquee trick.
function LedgerScroll({ exiting = false }: LedgerScrollProps) {
    const prefersReducedMotion = useReducedMotion()

    return (
        <div aria-hidden className="absolute inset-0 -z-10 overflow-hidden">
            <motion.div
                className="flex flex-col"
                animate={prefersReducedMotion ? undefined : { y: ["0%", "-50%"] }}
                transition={{ duration: LOOP_DURATION, ease: "linear", repeat: Infinity }}>
                {[...ROWS, ...ROWS].map((row, i) => (
                    <LedgerRow key={i} {...row} />
                ))}
            </motion.div>
            <motion.div
                className="absolute inset-0 bg-background"
                initial={{ opacity: 1 }}
                animate={{ opacity: exiting ? 1 : 0 }}
                transition={{ duration: prefersReducedMotion ? 0 : exiting ? 0.5 : 5, ease: "easeInOut" }}
            />
        </div>
    )
}

export default LedgerScroll;
