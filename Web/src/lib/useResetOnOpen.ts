import { useState } from "react"

// Re-initialise a dialog's form each time it opens (or opens for a different
// record), using React's "adjust state while rendering" pattern instead of an
// effect, so there's no flash of stale values and no cascading render.
export function useResetOnOpen(open: boolean, key: unknown, reset: () => void) {
    const [prev, setPrev] = useState<{ open: boolean; key: unknown }>({ open: false, key: undefined })
    if (open !== prev.open || (open && key !== prev.key)) {
        setPrev({ open, key })
        if (open) reset()
    }
}
