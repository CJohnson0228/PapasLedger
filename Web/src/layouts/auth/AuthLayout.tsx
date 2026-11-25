import { useEffect, useRef, useState } from "react"
import { Outlet, useBlocker, useLocation, useNavigate, useOutletContext, type BlockerFunction } from "react-router"
import { clsx } from "clsx"
import { motion, useReducedMotion } from "motion/react"
import Card from "../../components/global/Card.tsx"
import CyclingText from "../../components/global/CyclingText.tsx"
import Button from "../../components/global/Button.tsx"

// ---- types ----
type AuthMode = 'login' | 'register'

// ---- constants ----
const MotionCard = motion.create(Card)
const CARD_FADE_MS = 500
const CARD_HEIGHT = "h-[35rem]"
const SUBTITLE_ENTER_MS = 700
const SUBTITLE_ENTER_STAGGER_MS = 25
const SUBTITLE_EXIT_MS = 450
const SUBTITLE_EXIT_STAGGER_MS = 20
const FORM_FADE_MS = 300

// ---- helpers ----
function wait(ms: number) {
    return new Promise<void>((resolve) => setTimeout(resolve, ms))
}

function strictAuthMode(pathname: string): AuthMode | null {
    if (pathname.endsWith("/auth/login")) return "login"
    if (pathname.endsWith("/auth/register")) return "register"
    return null
}

function modeFromPath(pathname: string): AuthMode {
    return pathname.endsWith("register") ? "register" : "login"
}

function labelFor(mode: AuthMode) {
    return mode === "login" ? "Login" : "Register"
}

const shouldBlockModeChange: BlockerFunction = ({ currentLocation, nextLocation }) => {
    const from = strictAuthMode(currentLocation.pathname)
    const to = strictAuthMode(nextLocation.pathname)
    return from !== null && to !== null && from !== to
}

// ---- component ----
function AuthLayout() {
    const location = useLocation()
    const navigate = useNavigate()
    const prefersReducedMotion = useReducedMotion()
    const mode = modeFromPath(location.pathname)
    const previousModeRef = useRef(mode)
    const [cardRevealed, setCardRevealed] = useState(!!prefersReducedMotion)
    const [contentRevealed, setContentRevealed] = useState(!!prefersReducedMotion)
    const [formVisible, setFormVisible] = useState(!!prefersReducedMotion)
    const [subtitleReversing, setSubtitleReversing] = useState(false)
    const [subtitleLabel, setSubtitleLabel] = useState(labelFor(mode))
    const blocker = useBlocker(shouldBlockModeChange)
    // Forward WelcomeLayout's context (beginExit) to Login/Register -- outlet
    // context only reaches the immediate child route otherwise.
    const welcomeContext = useOutletContext()

    useEffect(() => {
        if (prefersReducedMotion) return
        const revealTimeoutId = setTimeout(() => setCardRevealed(true), 20)
        const contentTimeoutId = setTimeout(() => {
            setContentRevealed(true)
            setFormVisible(true)
        }, CARD_FADE_MS)
        return () => {
            clearTimeout(revealTimeoutId)
            clearTimeout(contentTimeoutId)
        }
    }, [prefersReducedMotion])

    useEffect(() => {
        if (blocker.state !== "blocked") return

        if (prefersReducedMotion) {
            blocker.proceed()
            return
        }

        let cancelled = false
        const startTimeoutId = setTimeout(() => {
            if (cancelled) return
            setSubtitleReversing(true)
            setFormVisible(false)
            wait(SUBTITLE_EXIT_MS).then(() => {
                if (!cancelled) blocker.proceed()
            })
        }, 0)
        return () => {
            cancelled = true
            clearTimeout(startTimeoutId)
        }
    }, [blocker, prefersReducedMotion])

    useEffect(() => {
        if (mode === previousModeRef.current) return
        previousModeRef.current = mode
        setSubtitleLabel(labelFor(mode))
        setSubtitleReversing(false)
        setFormVisible(true)
    }, [mode])

    return (
        <div className="flex flex-row justify-center items-center w-full h-full">
            <MotionCard
                initial={{ opacity: 0 }}
                animate={{ opacity: cardRevealed ? 1 : 0 }}
                transition={{ duration: CARD_FADE_MS / 1000 }}
                className={clsx("flex flex-col items-center gap-4 w-full max-w-md", CARD_HEIGHT)}>
                <h1 className="font-title text-2xl md:text-5xl text-foreground">Papa's Ledger</h1>
                {contentRevealed && (
                    <>
                        <p className="font-sans text-sm md:text-lg text-foreground-muted tracking-wide">
                            <CyclingText
                                text={subtitleLabel}
                                totalMs={subtitleReversing ? SUBTITLE_EXIT_MS : SUBTITLE_ENTER_MS}
                                staggerMs={subtitleReversing ? SUBTITLE_EXIT_STAGGER_MS : SUBTITLE_ENTER_STAGGER_MS}
                                charWidthEm={0.95}
                                reverse={subtitleReversing}
                            />
                        </p>
                        <motion.div
                            className="w-full flex-1 flex flex-col items-center gap-3"
                            animate={{ opacity: formVisible ? 1 : 0 }}
                            transition={{ duration: FORM_FADE_MS / 1000 }}
                            style={{ pointerEvents: formVisible ? "auto" : "none" }}>
                            <div className="w-full flex-1 flex flex-col justify-center items-center">
                                <div className="w-full">
                                    <Outlet context={welcomeContext} />
                                </div>
                            </div>
                            <Button
                                variant="ghost"
                                color="blue"
                                onClick={() => navigate(mode === "login" ? "/auth/register" : "/auth/login")}
                                label={mode === "login" ? "Need an account? Register" : "Already have an account? Sign in"}
                            />
                        </motion.div>
                    </>
                )}
            </MotionCard>
        </div>
    )
}

export default AuthLayout;
