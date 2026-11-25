import { useEffect, useState } from "react"
import { useReducedMotion } from "motion/react"

// ---- types ----

interface CyclingCharProps {
    char: string
    delay: number
    cycleMs: number
    tickMs: number
    skip: boolean
    widthEm: number
    reverse: boolean
}

interface CyclingTextProps {
    text: string
    className?: string
    totalMs?: number // overall duration, first char starting to last char landing
    staggerMs?: number // delay added per character, left to right, for the ripple
    tickMs?: number // how fast a still-spinning character flips to a new random one
    // Fixed per-character box width, so the word doesn't jitter in total width
    // as random letters flip in and out. Tune per font/size: too narrow and
    // wide glyphs (m, w) spill into their neighbor; too wide and narrow
    // glyphs (i, l) look oddly spaced out. 0.7 fits Orbitron (the title);
    // a wider, more standard proportional font needs more room.
    charWidthEm?: number
    // false (default): entrance -- cycles in from random letters to the real
    // text. true: exit -- starts on the real text and cycles away to blank.
    reverse?: boolean
}

// ---- constants ----

const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz1234567890"

// ---- helpers ----

function randomLetter() {
    return ALPHABET[Math.floor(Math.random() * ALPHABET.length)]
}

function isCyclable(char: string) {
    return /[a-zA-Z0-9]/.test(char)
}

// ---- components ----

function CyclingChar({ char, delay, cycleMs, tickMs, skip, widthEm, reverse }: CyclingCharProps) {
    // Entrance: start random (or static for punctuation/space), land on the
    // real character. Reverse: start already on the real character, land on
    // blank -- same mechanism, inverted start/end.
    const [display, setDisplay] = useState(() => {
        if (reverse) return char
        return isCyclable(char) ? randomLetter() : char
    })
    const target = reverse ? "" : char

    useEffect(() => {
        if (skip) return

        if (!isCyclable(char)) {
            // Nothing meaningful to spin (space/punctuation) -- just switch
            // directly, on the same ripple timing as its cyclable neighbors.
            const timeoutId = setTimeout(() => setDisplay(target), delay + cycleMs)
            return () => clearTimeout(timeoutId)
        }

        let intervalId: ReturnType<typeof setInterval> | undefined
        let stopTimeoutId: ReturnType<typeof setTimeout> | undefined

        const startTimeoutId = setTimeout(() => {
            intervalId = setInterval(() => setDisplay(randomLetter()), tickMs)
            stopTimeoutId = setTimeout(() => {
                if (intervalId) clearInterval(intervalId)
                setDisplay(target)
            }, cycleMs)
        }, delay)

        return () => {
            clearTimeout(startTimeoutId)
            if (intervalId) clearInterval(intervalId)
            if (stopTimeoutId) clearTimeout(stopTimeoutId)
        }
    }, [char, delay, cycleMs, tickMs, skip, target])

    const shown = skip ? target : display

    return (
        <span className="inline-block text-center" style={{ width: `${widthEm}em` }}>
            {shown === "" || shown === " " ? " " : shown}
        </span>
    )
}

// Gas-pump / slot-machine style reveal: each character spins through random
// letters before landing on its real one (or, reversed, starts landed and
// spins away to blank), left to right in a ripple.
function CyclingText({ text, className, totalMs = 3000, staggerMs = 70, tickMs = 50, charWidthEm = 0.7, reverse = false }: CyclingTextProps) {
    const prefersReducedMotion = useReducedMotion()
    const cycleMs = totalMs - (text.length - 1) * staggerMs

    return (
        <span className={className}>
            {text.split("").map((char, i) => (
                <CyclingChar
                    key={i}
                    char={char}
                    delay={i * staggerMs}
                    cycleMs={cycleMs}
                    tickMs={tickMs}
                    skip={!!prefersReducedMotion}
                    widthEm={charWidthEm}
                    reverse={reverse}
                />
            ))}
        </span>
    )
}

export default CyclingText;
