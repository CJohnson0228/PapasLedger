import Icon from "./Icon.tsx"

function CategoryBadge({ name, color, icon }: { name?: string | null; color?: string | null; icon?: string | null }) {
    if (!name) return <span className="text-foreground-subtle text-xs">Uncategorized</span>
    return (
        <span className="inline-flex items-center gap-1.5 text-xs font-medium rounded-full px-2 py-0.5 max-w-full"
            style={{ color: color ?? undefined, backgroundColor: `${color ?? "#8d8c96"}1f` }}>
            <Icon name={icon} size={12} />
            <span className="truncate">{name}</span>
        </span>
    )
}

export default CategoryBadge
