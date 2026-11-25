import { useState } from "react"
import { Outlet } from "react-router"
import LedgerScroll from "../../components/splash/LedgerScroll.tsx"

// ---- types ----

export interface WelcomeOutletContext {
    // Call this right before navigating away from the whole Splash/Auth flow
    // (e.g. after a successful login, heading to the dashboard) so the
    // shared background fades to black instead of just disappearing with
    // this layout on unmount.
    // TODO: actually call this from Login/Register once a dashboard route
    // exists to navigate to on successful auth.
    beginExit: () => void
}

// ---- component ----

// Hosts the ambient scrolling-ledger background shared by the Splash screen
// and the Auth screens, mounted once so it fades in on first entry and
// persists (not remounted/restarted) across navigation between them.
function WelcomeLayout() {
    const [exiting, setExiting] = useState(false)

    return (
        <div className="relative isolate w-full h-full">
            <LedgerScroll exiting={exiting} />
            <Outlet context={{ beginExit: () => setExiting(true) } satisfies WelcomeOutletContext} />
        </div>
    )
}

export default WelcomeLayout;
