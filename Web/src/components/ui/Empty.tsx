import type { ReactNode } from "react"
import Icon from "./Icon.tsx"
import type { IconName } from "../../theme/icons.ts"

function Empty({ icon = "info", title, children }: { icon?: IconName; title: string; children?: ReactNode }) {
    return (
        <div className="flex flex-col items-center justify-center text-center gap-2 py-10 px-6 text-foreground-muted">
            <span className="grid place-items-center size-10 rounded-full bg-elevated text-foreground-subtle"><Icon name={icon} size={18} /></span>
            <p className="text-sm font-medium text-foreground">{title}</p>
            {children && <div className="text-sm max-w-sm">{children}</div>}
        </div>
    )
}

export default Empty
