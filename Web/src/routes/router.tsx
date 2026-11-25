import { createBrowserRouter, Navigate } from "react-router";
import AppLayout from "../layouts/app/AppLayout.tsx";
import WelcomeLayout from "../layouts/welcome/WelcomeLayout.tsx";
import Splash from "./Splash.tsx";
import AuthLayout from "../layouts/auth/AuthLayout.tsx";
import Login from "./auth/Login.tsx";
import Register from "./auth/Register.tsx";
import AppShell from "../layouts/app/AppShell.tsx";
import Dashboard from "./app/Dashboard.tsx";
import AccountPage from "./app/AccountPage.tsx";
import Budgets from "./app/Budgets.tsx";
import Reports from "./app/Reports.tsx";
import Categories from "./app/Categories.tsx";
import Import from "./app/Import.tsx";
import Settings from "./app/Settings.tsx";

export const router = createBrowserRouter([
    {
        path: "/",
        element: <AppLayout />,
        children: [
            {
                // Pathless layout: shares the scrolling-ledger background
                // across Splash and Auth without adding a URL segment.
                Component: WelcomeLayout,
                children: [
                    // Splash Screen
                    { index: true, Component: Splash },
                    // Auth Screens
                    {
                        path: "auth",
                        Component: AuthLayout,
                        children: [
                            { path: "login", Component: Login },
                            { path: "register", Component: Register },
                        ]
                    },
                ]
            },
            // Signed-in app (redirects to login when there's no session)
            {
                Component: AppShell,
                children: [
                    { path: "dashboard", Component: Dashboard },
                    { path: "accounts/:accountId", Component: AccountPage },
                    { path: "budgets", Component: Budgets },
                    { path: "reports", Component: Reports },
                    { path: "categories", Component: Categories },
                    { path: "import", Component: Import },
                    { path: "settings", Component: Settings },
                ]
            },
            { path: "*", element: <Navigate to="/" replace /> },
        ]
    },
]);
