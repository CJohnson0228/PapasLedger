import { clsx } from "clsx"

// ---- types ----

interface PaperProps {
    children?: React.ReactNode
    className?: string
}

// ---- constants ----

const DEFAULT_STYLES = "bg-paper border-subtle"

// ---- component ----

function Paper({ children, className }: PaperProps) {
    return (
        <div className={clsx(className, DEFAULT_STYLES)}>
            {children}
        </div>
    )
}

export default Paper;
