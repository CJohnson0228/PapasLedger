# Legacy Backup Import — Schema Reference

Source: `Orig4Reference/Papas-Ledger` (the original 2022 Electron app, gitignored — reference only, not part of this repo).

This doc exists to answer one question: **what does a backup file from the old app contain, and how do we map it into the new Supabase schema when Papa creates his account?**

## 1. How the old app stored and exported data

- State lived in Redux, persisted to the Electron renderer's `localStorage` via `redux-persist` (`src/redux/store.js`). Single reducer key: `accounts`.
- There is no database file, sqlite, etc. — everything is one JSON-serializable array in memory/localStorage.
- **Backup export** (`public/electron.js`, `saveFile` IPC handler): writes `JSON.stringify(accounts)` verbatim to `papasledgerBackup<MMDDYYYY>-<HHmm>.json` in the OS user-data dir.
- **Backup import** (`loadFile` IPC handler + `MenuBar.js`): reads the file, `JSON.parse`s it, and dispatches `updateFromBackup(parsed)`, which wholesale replaces the in-memory `accounts` array.

**Conclusion: a backup file's root is a JSON array of Account objects.** No wrapper object, no version field, no metadata — just `[ {account}, {account}, ... ]`.

## 2. Schema of the backup JSON

### Account object

```jsonc
{
  "name": "Checking",                 // string, unique within the file (UI blocks duplicate names)
  "id": "3f6e2b1a-...",               // uuid v4, generated client-side with the `uuid` package
  "openningBalance": 500,             // number — note the typo "openning" (kept as-is in source)
  "currentBalance": 812.44,           // number — CACHED running total, recomputed on every Ledger render
  "entries": [ /* Entry objects, see below */ ],
  "notes": [ /* Note objects, see below */ ]
}
```

### Entry objects — two shapes

**(a) The auto-generated opening-balance entry** (always `entries[0]`, created once when the account is made):

```jsonc
{
  "date": "1650000000000",   // stringified epoch-ms (see "Date encoding" below)
  "id": "9c1f...-uuid",
  "payee": "Openning Balance",  // exact sentinel string, sort logic special-cases it to always sort first
  "amount": 500,              // number
  "reconcile": true
  // NOTE: no "category", "checkNum", or "balance" keys on this one
}
```

**(b) Ordinary entries** (`utils/coreFunctions.js:handleBuildLedgerItem`):

```jsonc
{
  "date": "1651234567890",    // stringified epoch-ms
  "id": "7ad2...-uuid",
  "checkNum": "1042",         // string, user-entered. OFTEN MISSING (see quirks below)
  "payee": "Kroger",
  "category": "Food",         // one of a fixed list, or " " (single space) sentinel for "none"
  "amount": "45.00",          // TYPE VARIES — see "amount typing bug" below
  "balance": 0,               // CACHED running balance after this entry — recomputed client-side, don't trust it
  "reconcile": false
}
```

Fixed category list (`coreFunctions.js`): `" ", "Cash", "Entertainment", "Food", "Insurance", "Investment", "Loan Payment", "Medical/Healthcare", "Mortgage", "Personal Spending", "Rent", "Savings", "Transportation", "Utilities"`. The leading `" "` is the blank/unset value, not an empty string.

### Note object (bank-reconciliation notes, `RegisterNoteAddModal` -> `handleNoteItem`)

```jsonc
{
  "date": "1651234567890",   // stringified epoch-ms
  "CB": 812.44,              // checkbook balance at time of reconciliation
  "outstanding": 45.00,      // sum of outstanding (uncleared) items
  "BB": 857.44,              // bank-stated balance
  "Difference": "0.00"       // CB + outstanding - BB, also has the toFixed string-typing quirk
  // NOTE: no "id" field. Deleted/sorted purely by array index.
}
```

## 3. Data quirks to handle defensively in the importer

These are real bugs/inconsistencies in the 2022 app — the import script must normalize around them, not assume clean data:

1. **`amount` type is inconsistent.** For deposits, `handleBuildLedgerItem` does `parseFloat(amount).toFixed(2)`, which returns a **string** (`"45.00"`). For expenses, it does `-parseFloat(amount).toFixed(2)`, where the unary minus coerces that string back to a **number** (`-45`, precision beyond `.00` not guaranteed to print but numerically fine). So `amount` may be either a JS string or number in the same file. Always normalize with `Number(entry.amount)` before writing to Postgres.
2. **`checkNum` may be entirely absent**, not just empty. It's `undefined` in React state for deposits (the field isn't rendered), and `JSON.stringify` drops keys with `undefined` values. Use `entry.checkNum ?? null`.
3. **`category` may be missing or `" "`** (a literal single space) — both mean "uncategorized." Normalize both to `null` or a real "Uncategorized" value.
4. **`date` is a stringified epoch-millisecond number**, e.g. `"1651234567890"` — produced by `JSON.stringify(new Date(x).getTime())`. To get a real date: `new Date(Number(entry.date))`.
5. **`balance` (per entry) and `currentBalance` (per account) are caches, not source of truth.** The old app recomputes them client-side on every render from the entries in date order (`Ledger.js`). **Do not import these values as authoritative** — recompute running/current balance from `openningBalance` + ordered entry amounts in the new system, and let Postgres (a view, generated column, or a trigger) own it going forward.
6. **The opening-balance entry is really `account.openningBalance` in disguise.** It duplicates data already on the account object. Decide once: either (a) import it as a normal transaction row tagged specially (e.g. `payee = 'Opening Balance'`, `is_opening_balance = true`), or (b) drop it from the entries import and only use `account.openningBalance`. Recommend (a) — keeps the ledger's transaction history intact and matches what Papa is used to seeing.
7. **No schema version / no file identification.** There's nothing in the file that says "this is a Papa's Ledger backup" — validate structurally (must be an array; each item must have `name`, `id`, `entries` array) before trusting it, and reject/report clearly on anything else.
8. **Account `id` and entry `id` are legacy client-generated UUIDv4s**, not related to any server-side identity. Fine to reuse as history references but do not assume they're globally unique against future Supabase-generated ids — treat them as an opaque legacy key, not a primary key.
9. **Duplicate account names are the only uniqueness the old app enforced**, and only in-memory against whatever's *currently loaded* — a backup file itself could theoretically contain duplicate names if hand-edited. Don't assume uniqueness; dedupe/report if found.

## 4. Suggested new schema (Supabase/Postgres)

Sketch — adjust naming to match whatever you've already started in `supabase/migrations`:

```sql
create table accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  opening_balance numeric(12,2) not null default 0,
  opening_date timestamptz not null,
  legacy_id uuid,              -- original id from the old app's backup, null for new accounts
  created_at timestamptz not null default now()
);

create table transactions (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references accounts(id) on delete cascade,
  occurred_on timestamptz not null,
  payee text,
  category text,
  check_num text,
  amount numeric(12,2) not null,   -- positive = deposit, negative = expense, consistent with old sign convention
  reconciled boolean not null default false,
  is_opening_balance boolean not null default false,
  legacy_id uuid,
  created_at timestamptz not null default now()
);
-- running balance: a view (sum over amount ordered by occurred_on, id) or a materialized column kept
-- current via trigger -- do NOT store a client-cached balance as the source of truth.

create table reconciliation_notes (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references accounts(id) on delete cascade,
  noted_on timestamptz not null,
  checkbook_balance numeric(12,2) not null,
  outstanding_total numeric(12,2) not null,
  bank_balance numeric(12,2) not null,
  difference numeric(12,2) not null,
  created_at timestamptz not null default now()
);
```

`legacy_id` columns are the important bit: they let the import be **idempotent**. If Papa re-runs the import (or you re-run it while debugging), upsert on `legacy_id` instead of blindly inserting duplicates.

## 5. Suggested import flow

1. On account creation (or from a settings page later), offer **"Import from Papa's Ledger backup"** — a file picker accepting `.json`.
2. Parse client-side (or in an Edge Function, if you'd rather not trust the browser with the whole file): validate it's an array of account-shaped objects per section 3.7 before doing anything else.
3. Build a **preview**: account names, entry counts, date ranges, running total per account — show it to the user and require confirmation before writing anything. (Given this is for your father, a clear "here's what will be imported" screen matters more than raw automation.)
4. On confirm, insert in order per account, in a single DB transaction (or Supabase RPC) so a failure partway through doesn't leave a half-imported ledger:
   - `accounts` row (map `name`, `openningBalance` -> `opening_balance`, first entry's date or account creation context -> `opening_date`, `id` -> `legacy_id`).
   - `transactions` rows for every entry (including the opening-balance entry, flagged via `is_opening_balance`), applying the normalization rules in section 3.
   - `reconciliation_notes` rows for every note.
5. Recompute and store (or just rely on a view for) running balances — never copy `balance`/`currentBalance` from the file.
6. Keep the original uploaded JSON in Supabase Storage (private bucket, one per user) as an audit trail / fallback, in case a mapping bug is found later and you need to re-import.

## 6. Open questions for you to decide before writing the importer

- Should re-running an import for the same account **merge** (upsert by `legacy_id`) or **refuse** if data already exists? Given this is a one-time onboarding step for one real user (Papa), refuse-with-clear-error is probably simplest and safest.
- Do you want category values freeform (as today) or migrated into a proper lookup table/enum now that you control the schema? If you enumerate, you'll need a mapping table from the old fixed list (section 2) to new category ids, plus a fallback bucket for anything unexpected.
- Multi-currency isn't a concern here (old app is USD-only, hardcoded in `currencyFormat`), so no conversion logic needed — just carry the numeric values through.

## 7. Implementation (November 2026)

The importer is built: `supabase/migrations/20261124000300_legacy_import.sql`, with the UI under **Import backup** in both Web and Desktop.

Decisions on the open questions in §6:

- **Re-import → refuse.** If any account's legacy `id` already exists for the user, nothing is written and the error lists the accounts. `undo_legacy_import(import_id)` removes everything an import created, so a bad import can be redone.
- **Categories → per-user table**, seeded with the legacy list (`categories.legacy_name` holds the original string). Unknown category strings in a file become new categories, and the preview lists them.
- **Opening-balance entry → option (a)**: kept as the account's protected opening-balance transaction (`is_opening_balance`), with its legacy id preserved.
- **Dates** are converted from epoch-ms to calendar dates in the user's timezone (the client sends it; it falls back to `profiles.timezone`).
- **Preview = real import.** A dry run performs the full import in a subtransaction and then rolls it back, so the preview comes from the same code that does the real import.
- **Cached balances** in the file are ignored. Where they differ from the recalculated balance, the preview shows a warning.
- **Audit trail**: the original file is stored verbatim in `legacy_imports.payload` (a table rather than Storage, so one RPC call does everything).

`docs/fixtures/sample-legacy-backup.json` is a synthetic backup containing every quirk listed in §3: string/number amounts, missing `checkNum`/`category`, `" "` categories, stale cached balances and an unreadable date. Use it to try the importer.
