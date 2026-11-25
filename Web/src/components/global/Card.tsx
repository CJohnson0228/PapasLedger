import { forwardRef } from "react"
import { clsx } from "clsx"

// ---- types ----

interface CardProps extends React.HTMLAttributes<HTMLDivElement> {
    children?: React.ReactNode
    className?: string
}

// ---- constants ----

const DEFAULT_STYLES = "bg-card/30 backdrop-blur-md p-3 rounded-lg border-subtle"

// ---- component ----

// forwardRef + spread ...rest (so `style`, etc. pass through) lets this be
// wrapped as `motion.create(Card)` -- Motion then animates the Card element
// itself rather than an ancestor of it, which matters here: animating the
// opacity of an ancestor of a backdrop-filter element is a known rendering
// trouble spot (the blurred element can pop in instead of fading smoothly).
const Card = forwardRef<HTMLDivElement, CardProps>(function Card({ children, className, ...rest }, ref) {
    return (
        <div ref={ref} className={clsx(className, DEFAULT_STYLES)} {...rest}>
            {children}
        </div>
    )
})

export default Card;
