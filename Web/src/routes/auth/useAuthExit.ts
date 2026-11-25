import { useNavigate, useOutletContext } from "react-router"
import type { WelcomeOutletContext } from "../../layouts/welcome/WelcomeLayout.tsx"

const BACKGROUND_FADE_MS = 500 // matches LedgerScroll's exit fade

// After a successful sign-in/up: fade the shared welcome background to black,
// then enter the app.
export function useAuthExit() {
    const navigate = useNavigate()
    const { beginExit } = useOutletContext<WelcomeOutletContext>()
    return (to = "/dashboard") => {
        beginExit()
        setTimeout(() => navigate(to, { replace: true }), BACKGROUND_FADE_MS)
    }
}
