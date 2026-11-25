import { clsx } from "clsx"
import type { ReactNode } from "react"
import Icon from "./Icon.tsx"
import type { IconName } from "../../theme/icons.ts"

interface PanelProps {
    title?: ReactNode
    icon?: IconName
    actions?: ReactNode
    children?: ReactNode
    className?: string
    bodyClassName?: string
}

// The demo's card: near-black surface, hairline border, compact header.
function Panel({ title, icon, actions, children, className, bodyClassName }: PanelProps) {
    return (
        <section className={clsx("bg-card border-subtle rounded-lg flex flex-col min-w-0", className)}>
            {(title || actions) && (
                <header className="flex items-center justify-between gap-3 px-4 pt-3.5 pb-2 min-h-12">
                    <h2 className="flex items-center gap-2 text-sm font-medium text-foreground truncate">
                        {icon && <Icon name={icon} size={15} className="text-foreground-muted" />}
                        {title}
                    </h2>
                    {actions && <div className="flex items-center gap-1.5 shrink-0">{actions}</div>}
                </header>
            )}
            <div className={clsx("flex-1 min-h-0", bodyClassName ?? "px-4 pb-4")}>{children}</div>
        </section>
    )
}

export default Panel
