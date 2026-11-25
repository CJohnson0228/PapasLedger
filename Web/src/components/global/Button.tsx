import { clsx } from "clsx"
import type { ReactNode } from "react"
import Icon from "../ui/Icon.tsx"
import type { IconName } from "../../theme/icons.ts"

// ---- types ----
type ButtonVariant = 'filled' | 'outlined' | 'ghost'
type ButtonColor = 'neutral' | 'red' | 'orange' | 'yellow' | 'green' | 'blue' | 'purple'
type ButtonSize = 'sm' | 'md'

interface ButtonProps {
    variant?: ButtonVariant
    color?: ButtonColor
    size?: ButtonSize
    label?: ReactNode
    icon?: IconName
    type?: 'button' | 'submit'
    disabled?: boolean
    loading?: boolean
    className?: string
    title?: string
    onClick?: () => void
}

// ---- constants ----
const VARIANT_STYLES: Record<ButtonColor, Record<ButtonVariant, string>> = {
    neutral: {
        filled: "bg-elevated text-foreground border border-border-strong hover:bg-active",
        outlined: "bg-transparent border border-border-strong text-foreground hover:bg-elevated",
        ghost: "bg-transparent text-foreground-muted hover:text-foreground hover:bg-elevated",
    },
    red: {
        filled: "bg-red text-background hover:brightness-110",
        outlined: "bg-transparent border border-red/60 text-red hover:bg-red/10",
        ghost: "bg-transparent text-red hover:bg-red/10",
    },
    orange: {
        filled: "bg-orange text-background hover:brightness-110",
        outlined: "bg-transparent border border-orange/60 text-orange hover:bg-orange/10",
        ghost: "bg-transparent text-orange hover:bg-orange/10",
    },
    yellow: {
        filled: "bg-yellow text-background hover:brightness-110",
        outlined: "bg-transparent border border-yellow/60 text-yellow hover:bg-yellow/10",
        ghost: "bg-transparent text-yellow hover:bg-yellow/10",
    },
    green: {
        filled: "bg-green text-background hover:brightness-110",
        outlined: "bg-transparent border border-green/60 text-green hover:bg-green/10",
        ghost: "bg-transparent text-green hover:bg-green/10",
    },
    blue: {
        filled: "bg-blue text-foreground hover:brightness-110",
        outlined: "bg-transparent border border-blue/60 text-blue hover:bg-blue/10",
        ghost: "bg-transparent text-blue hover:bg-blue/10",
    },
    purple: {
        filled: "bg-purple text-foreground hover:brightness-110",
        outlined: "bg-transparent border border-purple/60 text-purple hover:bg-purple/10",
        ghost: "bg-transparent text-purple hover:bg-purple/10",
    },
}

const SIZE_STYLES: Record<ButtonSize, string> = {
    sm: "h-8 px-3 text-xs gap-1.5",
    md: "h-10 px-4 text-sm gap-2",
}

const BASE_STYLES = "inline-flex items-center justify-center rounded-md font-sans font-medium cursor-pointer select-none whitespace-nowrap transition-all duration-150 ease-out active:scale-[0.97] active:brightness-90 disabled:opacity-40 disabled:pointer-events-none"

// ---- component ----
function Button({
    variant = 'ghost',
    color = 'neutral',
    size = 'md',
    label,
    icon,
    type = 'button',
    disabled,
    loading,
    className,
    title,
    onClick
}: ButtonProps) {
    return (
        <button
            type={type}
            title={title}
            disabled={disabled || loading}
            onClick={onClick}
            className={clsx(BASE_STYLES, SIZE_STYLES[size], VARIANT_STYLES[color][variant], className)}>
            {icon && <Icon name={icon} size={size === 'sm' ? 14 : 16} className={clsx(loading && "animate-spin")} />}
            {label}
        </button>
    )
}

export default Button;
