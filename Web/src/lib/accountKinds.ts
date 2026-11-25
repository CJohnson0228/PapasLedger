import type { IconName } from "../theme/icons.ts"

export const ACCOUNT_KINDS = [
    { value: "checking", label: "Checking" },
    { value: "savings", label: "Savings" },
    { value: "credit", label: "Credit card" },
    { value: "cash", label: "Cash" },
    { value: "investment", label: "Investment" },
    { value: "other", label: "Other" },
]

export const ACCOUNT_ICON: Record<string, IconName> = {
    checking: "landmark", savings: "piggy-bank", credit: "credit-card", cash: "banknote", investment: "trending-up", other: "wallet",
}
