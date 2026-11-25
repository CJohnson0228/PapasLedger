# Papa's Ledger

A modern rebuild of the 2022 Papa's Ledger checkbook app (Electron, kept for reference in `Orig4Reference/`, gitignored).
Three clients share one Supabase backend, so Papa can use any of them and see the same data:

| Folder | What | Stack |
|---|---|---|
| `supabase/` | Database, auth, reporting RPCs, legacy importer | Postgres 17 + Supabase |
| `Web/` | Browser app | Vite, React 19, Tailwind 4, TanStack Query, Jotai |
| `Desktop/` | Native app | C++20, Qt 6.8+ / QML |
| `Mobile/` | _not started_ | |
| `theme/` | **Single source of truth** for colors, fonts, icons | `tokens.json` → generated CSS + QML |
| `docs/` | Legacy backup format, sample fixture | |

## Features (all clients)

- Accounts with an opening balance, a ledger with **Year → Month tabs**, debit/credit/running balance, and **reconcile checkboxes**. Reconciled entries are locked, as before.
- **Register notes** (bank reconciliation): checkbook + outstanding − bank = difference.
- **Editable categories**, seeded from the old fixed list.
- **Budgets**: monthly limit per category, either household-wide (all accounts) or for a single account.
- **Charts** for the whole household or any account: balance/net worth over time, income vs spending, spending by category, budget vs actual.
- **Import a legacy backup** (`papasledgerBackup*.json`): dry-run preview → confirm → undo if needed.
- **Live sync**: a change in one app appears in the others within a second (Supabase Realtime).

## Getting started

### 1. Backend (local)

Requires Docker (your user must be in the `docker` group).

```sh
npx supabase start          # from the repo root; prints URLs + keys
npx supabase db reset       # apply migrations + seed
```

Local demo login (seeded): **demo@papasledger.local / papasledger**. Studio: http://127.0.0.1:54323

### 2. Web

```sh
cd Web
npm install
npm run dev                 # http://localhost:5173
```

`Web/.env.local` holds `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` (from `supabase start`).

### 3. Desktop

Open `Desktop/` in CLion, or:

```sh
cd Desktop
cmake -S . -B build -G Ninja
cmake --build build
./build/PapasLedger
```

By default it connects to the local stack. To point it at a hosted project:

```sh
cmake -B build -DPAPAS_SUPABASE_URL=https://<ref>.supabase.co -DPAPAS_SUPABASE_ANON_KEY=<publishable key>
# or at run time:
SUPABASE_URL=... SUPABASE_ANON_KEY=... ./build/PapasLedger
```

The session is remembered between launches (refresh token in QSettings).

**Screenshot tour (dev aid):** `PAPAS_SCREENSHOT_DIR=/tmp/shots ./build/PapasLedger` saves the splash, then every page when a saved session exists (otherwise the sign-in and register cards), and quits. Add `PAPAS_SCREENSHOT_LOGIN="demo@papasledger.local papasledger"` to sign in through the form first. `QT_QPA_PLATFORM=offscreen` runs it headless, but the offscreen platform does not render the sign-in card's blur — run on a real display to check that.

## Theme

Edit `theme/tokens.json`, then:

```sh
node theme/build.mjs        # or: cd Web && npm run theme
```

That regenerates `Web/src/styles/theme.css`, `Web/src/theme/{tokens,icons}.ts`, `Web/public/fonts/`, `Desktop/styles/Theme.qml` and `Desktop/assets/icons/` (+ `icons.cmake`).
**Don't edit the generated files by hand.** The base palette was sampled from `Desktop/demo-theme.png`. The chart palette was checked for colorblind safety (in dark mode, against the card background).

Icons are [Lucide](https://lucide.dev). A category's `icon` column holds a Lucide name and renders identically in both apps. To add an icon, add its name to `icons` or `categoryIcons` in `tokens.json` and rebuild.

## Database at a glance

`supabase/migrations/`:

- **`…_core_schema.sql`**: `profiles`, `categories`, `accounts`, `transactions`, `reconciliation_notes`, `budgets`, `legacy_imports`, RLS (every row is owned by `auth.uid()`; composite foreign keys mean a row can't point at someone else's account or category), the opening-balance trigger, new-user seeding, and two views:
  - `ledger_entries`: transactions with `running_balance` (the opening balance always sorts first)
  - `account_summaries`: accounts with current/reconciled/outstanding balances
- **`…_reporting.sql`**: `report_balance_history`, `report_cashflow`, `report_category_totals`, `report_budget_status`, `ledger_months`, `payee_suggestions`. **Every number on every chart comes from these**, so the apps can't disagree.
- **`…_legacy_import.sql`**: `import_legacy_backup(payload, file_name, timezone, dry_run)` and `undo_legacy_import(id)`. See `docs/legacy-backup-import.md`.

Conventions: `amount > 0` = deposit, `< 0` = payment. Ledger dates are Postgres `date` (calendar days, never timestamps). Balances are always derived, never stored.

After changing the schema, regenerate the web types: `cd Web && npm run gen:types`.
