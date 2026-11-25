import { useEffect, useState } from "react"
import { useNavigate } from "react-router"
import { motion, useReducedMotion } from "motion/react"
import Button from "../components/global/Button.tsx"
import CyclingText from "../components/global/CyclingText.tsx"

// ---- constants ----

const TITLE_DURATION_MS = 3000
const SUBTITLE_DURATION_MS = 1200
const SUBTITLE_STAGGER_MS = 25
const BUTTON_DELAY_MS = 400 // beat after the subtitle lands before the button appears

// Exit cascade, in order: button fade, subtitle slot-machines to nothing,
// title slot-machines to nothing -- then navigate. The shared background
// (WelcomeLayout) is not part of this cascade: it belongs to the whole
// Splash/Auth flow, not just Splash, and fades out via its own mechanic
// (see WelcomeOutletContext.beginExit) once that flow actually ends.
// Reverse cycles get their own (faster) timing than the entrance ones.
const EXIT_BUTTON_MS = 250
const SUBTITLE_EXIT_MS = 700
const SUBTITLE_EXIT_STAGGER_MS = 20
const TITLE_EXIT_MS = 1100
const TITLE_EXIT_STAGGER_MS = 60

// ---- helpers ----

function wait(ms: number) {
    return new Promise<void>((resolve) => setTimeout(resolve, ms))
}

// ---- component ----

function Splash() {
    const navigate = useNavigate()
    const prefersReducedMotion = useReducedMotion()
    const [subtitleRevealed, setSubtitleRevealed] = useState(!!prefersReducedMotion)
    const [buttonRevealed, setButtonRevealed] = useState(!!prefersReducedMotion)
    const [titleReversing, setTitleReversing] = useState(false)
    const [subtitleReversing, setSubtitleReversing] = useState(false)
    const [exiting, setExiting] = useState(false)

    useEffect(() => {
        if (prefersReducedMotion) return
        const subtitleTimeoutId = setTimeout(() => setSubtitleRevealed(true), TITLE_DURATION_MS)
        const buttonTimeoutId = setTimeout(
            () => setButtonRevealed(true),
            TITLE_DURATION_MS + SUBTITLE_DURATION_MS + BUTTON_DELAY_MS
        )
        return () => {
            clearTimeout(subtitleTimeoutId)
            clearTimeout(buttonTimeoutId)
        }
    }, [prefersReducedMotion])

    async function handleBegin() {
        if (exiting) return
        setExiting(true)

        if (prefersReducedMotion) {
            navigate("/auth/login")
            return
        }

        setButtonRevealed(false)
        await wait(EXIT_BUTTON_MS)
        setSubtitleReversing(true)
        await wait(SUBTITLE_EXIT_MS)
        setTitleReversing(true)
        await wait(TITLE_EXIT_MS)
        navigate("/auth/login")
    }

    return (
        <div className="relative flex flex-col items-center justify-center w-full h-full">
            <CyclingText
                text="Papa's Ledger"
                className="font-title text-2xl md:text-5xl text-foreground"
                totalMs={titleReversing ? TITLE_EXIT_MS : TITLE_DURATION_MS}
                staggerMs={titleReversing ? TITLE_EXIT_STAGGER_MS : undefined}
                reverse={titleReversing}
            />
            {/* min-h reserves the subtitle's line height from the first paint, so
                mounting it doesn't grow the flex column and re-center the title. */}
            <p className="font-sans text-sm md:text-lg text-foreground-muted tracking-wide mt-2 min-h-[1.75rem]">
                {subtitleRevealed && (
                    <CyclingText
                        text="The checkbook, reimagined."
                        totalMs={subtitleReversing ? SUBTITLE_EXIT_MS : SUBTITLE_DURATION_MS}
                        staggerMs={subtitleReversing ? SUBTITLE_EXIT_STAGGER_MS : SUBTITLE_STAGGER_MS}
                        charWidthEm={0.95}
                        reverse={subtitleReversing}
                    />
                )}
            </p>
            <motion.div
                className="absolute bottom-10 inset-x-0 flex justify-center"
                initial={{ opacity: 0 }}
                animate={{ opacity: buttonRevealed ? 1 : 0 }}
                transition={{ duration: 0.5 }}
                style={{ pointerEvents: buttonRevealed ? "auto" : "none" }}>
                <Button label="Begin" onClick={handleBegin} variant="filled" color="blue"/>
            </motion.div>
        </div>
    )
}

export default Splash;
