import { Outlet } from "react-router";
import { useSessionSync } from "../../state/session.ts";

function AppLayout() {
    useSessionSync()
    return (
        <div className="bg-background text-foreground h-screen w-screen overflow-hidden">
            <Outlet />
        </div>
    )
}

export default AppLayout;
