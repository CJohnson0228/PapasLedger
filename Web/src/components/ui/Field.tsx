import { clsx } from "clsx"
import { forwardRef, type InputHTMLAttributes, type ReactNode, type SelectHTMLAttributes, type TextareaHTMLAttributes } from "react"

export const CONTROL =
    "w-full h-10 rounded-md bg-elevated border border-border-strong px-3 text-sm text-foreground placeholder:text-foreground-subtle outline-none transition-colors focus:border-blue focus:ring-2 focus:ring-blue/25 disabled:opacity-50"

interface FieldProps {
    label: string
    hint?: ReactNode
    error?: string | null
    children: ReactNode
    className?: string
}

export function Field({ label, hint, error, children, className }: FieldProps) {
    return (
        <label className={clsx("flex flex-col gap-1.5 min-w-0", className)}>
            <span className="text-xs font-medium text-foreground-muted">{label}</span>
            {children}
            {error ? <span className="text-xs text-red">{error}</span>
                : hint ? <span className="text-xs text-foreground-subtle">{hint}</span> : null}
        </label>
    )
}

export const Input = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(function Input({ className, ...rest }, ref) {
    return <input ref={ref} className={clsx(CONTROL, className)} {...rest} />
})

export function Select({ className, children, ...rest }: SelectHTMLAttributes<HTMLSelectElement>) {
    return (
        <select className={clsx(CONTROL, "appearance-none bg-[url('data:image/svg+xml;utf8,<svg xmlns=%22http://www.w3.org/2000/svg%22 width=%2216%22 height=%2216%22 viewBox=%220 0 24 24%22 fill=%22none%22 stroke=%22%238d8c96%22 stroke-width=%222%22><path d=%22m6 9 6 6 6-6%22/></svg>')] bg-no-repeat bg-position-[right_0.6rem_center] pr-9", className)} {...rest}>
            {children}
        </select>
    )
}

export function Textarea({ className, ...rest }: TextareaHTMLAttributes<HTMLTextAreaElement>) {
    return <textarea className={clsx(CONTROL, "h-auto min-h-20 py-2 resize-y", className)} {...rest} />
}

// Dollar input: text field that only accepts a non-negative money amount.
export function MoneyInput({ value, onChange, autoFocus, placeholder = "0.00", allowNegative = false }: {
    value: string; onChange: (v: string) => void; autoFocus?: boolean; placeholder?: string; allowNegative?: boolean
}) {
    const pattern = allowNegative ? /^-?\d*\.?\d{0,2}$/ : /^\d*\.?\d{0,2}$/
    return (
        <div className="relative">
            <span className="absolute left-3 top-1/2 -translate-y-1/2 text-sm text-foreground-subtle">$</span>
            <input
                inputMode="decimal"
                autoFocus={autoFocus}
                placeholder={placeholder}
                className={clsx(CONTROL, "pl-7 tabular")}
                value={value}
                onChange={(e) => {
                    const v = e.target.value.replace(/[$,\s]/g, "")
                    if (v === "" || pattern.test(v)) onChange(v)
                }}
            />
        </div>
    )
}
