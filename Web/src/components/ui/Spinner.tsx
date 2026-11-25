import Icon from "./Icon.tsx"

function Spinner({ label }: { label?: string }) {
    return (
        <div className="flex items-center justify-center gap-2 py-10 text-sm text-foreground-muted">
            <Icon name="circle" size={16} className="animate-ping text-blue" />
            {label ?? "Loading…"}
        </div>
    )
}

export default Spinner
