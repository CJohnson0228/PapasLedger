import { useLayoutEffect, useRef, useState } from "react"

// Track an element's rendered size so SVG charts fill their panel.
export function useSize<T extends HTMLElement>() {
    const ref = useRef<T>(null)
    const [size, setSize] = useState({ width: 0, height: 0 })
    useLayoutEffect(() => {
        const el = ref.current
        if (!el) return
        const ro = new ResizeObserver(([e]) => {
            const { width, height } = e.contentRect
            setSize((s) => (s.width === width && s.height === height ? s : { width, height }))
        })
        ro.observe(el)
        return () => ro.disconnect()
    }, [])
    return [ref, size] as const
}

// "Nice" axis ticks (1/2/5 x 10^n steps) covering [min, max].
export function niceTicks(min: number, max: number, count = 4): number[] {
    if (!isFinite(min) || !isFinite(max)) return [0]
    if (min === max) { max = min + 1; min = Math.min(0, min) }
    const raw = (max - min) / count
    const mag = Math.pow(10, Math.floor(Math.log10(raw)))
    const step = [1, 2, 2.5, 5, 10].map((m) => m * mag).find((s) => s >= raw) ?? raw
    const lo = Math.floor(min / step) * step
    const hi = Math.ceil(max / step) * step
    const out: number[] = []
    for (let v = lo; v <= hi + step / 2; v += step) out.push(Math.round(v * 100) / 100)
    return out
}

// Pick every k-th label so x-axis text never collides.
export function labelStride(n: number, width: number, minPx = 56) {
    return Math.max(1, Math.ceil(n / Math.max(1, Math.floor(width / minPx))))
}
