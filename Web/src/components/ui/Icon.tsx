import { iconMap, type IconName } from "../../theme/icons.ts"

interface IconProps {
    name: IconName | string | null | undefined
    size?: number
    className?: string
    strokeWidth?: number
}

// Lucide icon by name. Names are shared with Desktop (theme/tokens.json), so a
// category's `icon` column renders the same glyph in both apps.
function Icon({ name, size = 16, className, strokeWidth = 2 }: IconProps) {
    const Cmp = iconMap[(name ?? "tag") as IconName] ?? iconMap["tag"]
    return <Cmp size={size} className={className} strokeWidth={strokeWidth} aria-hidden />
}

export default Icon
