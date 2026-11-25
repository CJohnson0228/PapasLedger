-- =============================================================================
-- Papa's Ledger — core schema
--
-- Shared by Desktop (Qt), Web (React) and Mobile. Every row is owned by an
-- auth user; RLS restricts every table to `user_id = auth.uid()`.
--
-- Ownership integrity: child tables carry `user_id` and reference their parent
-- through a composite (id, user_id) foreign key, so a row can never point at a
-- different user's account/category even if a client sends a forged id.
--
-- Money: numeric(14,2). Sign convention matches the legacy app:
--   amount > 0  -> deposit / credit (inflow)
--   amount < 0  -> payment / debit  (outflow)
--
-- Balances are NEVER stored. They are derived from transactions
-- (see views `account_summaries` and `ledger_entries`).
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create or replace function public.tg_set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Profiles
-- ---------------------------------------------------------------------------

create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  display_name text check (display_name is null or length(display_name) <= 80),
  -- IANA zone used when converting legacy epoch-ms timestamps into calendar dates.
  timezone     text not null default 'UTC',
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.tg_set_updated_at();

-- ---------------------------------------------------------------------------
-- Categories (per-user, editable, seeded on sign-up)
-- ---------------------------------------------------------------------------

create type public.category_kind as enum ('expense', 'income');

create table public.categories (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name        text not null check (length(btrim(name)) between 1 and 60),
  kind        public.category_kind not null default 'expense',
  color       text not null default '#8d8c96' check (color ~ '^#[0-9a-fA-F]{6}$'),
  icon        text not null default 'tag' check (length(icon) <= 40),
  sort_order  integer not null default 0,
  archived    boolean not null default false,
  -- Name in the legacy fixed list this category was seeded from (import mapping).
  legacy_name text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (id, user_id)
);

create unique index categories_user_name_key on public.categories (user_id, lower(name));
create index categories_user_idx on public.categories (user_id, sort_order);

create trigger categories_updated_at before update on public.categories
  for each row execute function public.tg_set_updated_at();

-- ---------------------------------------------------------------------------
-- Accounts
-- ---------------------------------------------------------------------------

create table public.accounts (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name            text not null check (length(btrim(name)) between 1 and 60),
  kind            text not null default 'checking'
                    check (kind in ('checking', 'savings', 'credit', 'cash', 'investment', 'other')),
  opening_balance numeric(14,2) not null default 0,
  opening_date    date not null default current_date,
  color           text not null default '#3c70f0' check (color ~ '^#[0-9a-fA-F]{6}$'),
  sort_order      integer not null default 0,
  archived        boolean not null default false,
  -- `id` from a legacy backup file. Opaque key, used only to refuse re-imports.
  legacy_id       uuid,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (id, user_id)
);

-- The legacy app enforced unique account names; keep that (case-insensitive).
create unique index accounts_user_name_key on public.accounts (user_id, lower(name));
create unique index accounts_user_legacy_key on public.accounts (user_id, legacy_id) where legacy_id is not null;
create index accounts_user_idx on public.accounts (user_id, sort_order);

create trigger accounts_updated_at before update on public.accounts
  for each row execute function public.tg_set_updated_at();

-- ---------------------------------------------------------------------------
-- Transactions (ledger entries)
-- ---------------------------------------------------------------------------

create table public.transactions (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null default auth.uid(),
  account_id         uuid not null,
  occurred_on        date not null,
  payee              text not null default '' check (length(payee) <= 120),
  category_id        uuid,
  check_num          text check (check_num is null or length(check_num) <= 20),
  memo               text check (memo is null or length(memo) <= 500),
  amount             numeric(14,2) not null,
  reconciled         boolean not null default false,
  -- Exactly one per account, created/maintained by the accounts trigger below.
  is_opening_balance boolean not null default false,
  legacy_id          uuid,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  foreign key (account_id, user_id) references public.accounts (id, user_id) on delete cascade,
  foreign key (category_id, user_id) references public.categories (id, user_id) on delete set null (category_id)
);

create unique index transactions_one_opening_per_account
  on public.transactions (account_id) where is_opening_balance;
create index transactions_account_date_idx on public.transactions (account_id, occurred_on);
create index transactions_user_date_idx on public.transactions (user_id, occurred_on);
create index transactions_category_idx on public.transactions (category_id) where category_id is not null;
create index transactions_payee_idx on public.transactions (user_id, lower(payee));

create trigger transactions_updated_at before update on public.transactions
  for each row execute function public.tg_set_updated_at();

-- ---------------------------------------------------------------------------
-- Reconciliation ("register") notes
-- ---------------------------------------------------------------------------

create table public.reconciliation_notes (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null default auth.uid(),
  account_id        uuid not null,
  noted_on          date not null default current_date,
  checkbook_balance numeric(14,2) not null,
  outstanding_total numeric(14,2) not null,
  bank_balance      numeric(14,2) not null,
  -- Same formula as the legacy app: CB + outstanding - BB.
  --   > 0 : register (you) shows more than the bank   (green in UI)
  --   < 0 : bank shows more than the register         (red in UI)
  difference        numeric(14,2) generated always as
                      (checkbook_balance + outstanding_total - bank_balance) stored,
  memo              text check (memo is null or length(memo) <= 500),
  created_at        timestamptz not null default now(),
  foreign key (account_id, user_id) references public.accounts (id, user_id) on delete cascade
);

create index reconciliation_notes_account_idx on public.reconciliation_notes (account_id, noted_on);

-- ---------------------------------------------------------------------------
-- Budgets: standing monthly limit per category.
--   account_id IS NULL     -> user-wide (spending across all accounts)
--   account_id IS NOT NULL -> scoped to that one account
-- ---------------------------------------------------------------------------

create table public.budgets (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid(),
  category_id uuid not null,
  account_id  uuid,
  amount      numeric(14,2) not null check (amount >= 0),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  foreign key (category_id, user_id) references public.categories (id, user_id) on delete cascade,
  foreign key (account_id, user_id) references public.accounts (id, user_id) on delete cascade,
  unique nulls not distinct (user_id, category_id, account_id)
);

create trigger budgets_updated_at before update on public.budgets
  for each row execute function public.tg_set_updated_at();

-- ---------------------------------------------------------------------------
-- Legacy import audit trail
-- ---------------------------------------------------------------------------

create table public.legacy_imports (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  file_name   text,
  payload     jsonb not null,          -- the original file, verbatim
  summary     jsonb not null,
  account_ids uuid[] not null default '{}',
  imported_at timestamptz not null default now()
);

create index legacy_imports_user_idx on public.legacy_imports (user_id, imported_at desc);

-- =============================================================================
-- Opening-balance transaction management
-- =============================================================================

create or replace function public.tg_accounts_opening_balance()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.transactions
      (user_id, account_id, occurred_on, payee, amount, reconciled, is_opening_balance)
    values
      (new.user_id, new.id, new.opening_date, 'Opening Balance', new.opening_balance, true, true);
  elsif (new.opening_balance, new.opening_date) is distinct from (old.opening_balance, old.opening_date) then
    update public.transactions
       set amount = new.opening_balance,
           occurred_on = new.opening_date
     where account_id = new.id and is_opening_balance;
  end if;
  return null;
end;
$$;

create trigger accounts_opening_balance
  after insert or update of opening_balance, opening_date on public.accounts
  for each row execute function public.tg_accounts_opening_balance();

-- Clients may not edit/delete the opening-balance row directly — they edit the
-- account's opening_balance/opening_date instead. Trigger depth > 1 means the
-- change comes from the account trigger above or an FK cascade.
create or replace function public.tg_transactions_guard_opening()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if pg_trigger_depth() > 1 then
    return coalesce(new, old);
  end if;

  if tg_op = 'INSERT' then
    if new.is_opening_balance then
      raise exception 'Opening balance entries are created with the account'
        using errcode = 'check_violation';
    end if;
  elsif tg_op = 'UPDATE' then
    if new.is_opening_balance is distinct from old.is_opening_balance then
      raise exception 'Cannot change whether an entry is the opening balance'
        using errcode = 'check_violation';
    end if;
    if old.is_opening_balance and (
         new.amount is distinct from old.amount
      or new.occurred_on is distinct from old.occurred_on
      or new.account_id is distinct from old.account_id
      or new.reconciled is distinct from old.reconciled) then
      raise exception 'Edit the account''s opening balance instead of this entry'
        using errcode = 'check_violation';
    end if;
  elsif tg_op = 'DELETE' then
    if old.is_opening_balance then
      raise exception 'The opening balance entry cannot be deleted'
        using errcode = 'check_violation';
    end if;
  end if;
  return coalesce(new, old);
end;
$$;

create trigger transactions_guard_opening
  before insert or update or delete on public.transactions
  for each row execute function public.tg_transactions_guard_opening();

-- =============================================================================
-- New-user bootstrap: profile + default categories (the legacy fixed list)
-- =============================================================================

create or replace function public.seed_default_categories(p_user_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.categories (user_id, name, kind, color, icon, sort_order, legacy_name)
  values
    (p_user_id, 'Income',             'income',  '#1fd67f', 'wallet',        0, null),
    (p_user_id, 'Cash',               'expense', '#a3d93b', 'banknote',      1, 'Cash'),
    (p_user_id, 'Entertainment',      'expense', '#e45fb0', 'clapperboard',  2, 'Entertainment'),
    (p_user_id, 'Food',               'expense', '#fe8b4c', 'utensils',      3, 'Food'),
    (p_user_id, 'Insurance',          'expense', '#22c3d6', 'shield',        4, 'Insurance'),
    (p_user_id, 'Investment',         'expense', '#8b6cf6', 'trending-up',   5, 'Investment'),
    (p_user_id, 'Loan Payment',       'expense', '#6366f1', 'landmark',      6, 'Loan Payment'),
    (p_user_id, 'Medical/Healthcare', 'expense', '#f0506e', 'heart-pulse',   7, 'Medical/Healthcare'),
    (p_user_id, 'Mortgage',           'expense', '#3c70f0', 'house',         8, 'Mortgage'),
    (p_user_id, 'Personal Spending',  'expense', '#e2b714', 'shopping-bag',  9, 'Personal Spending'),
    (p_user_id, 'Rent',               'expense', '#2bb39a', 'key-round',    10, 'Rent'),
    (p_user_id, 'Savings',            'expense', '#5fd1a8', 'piggy-bank',   11, 'Savings'),
    (p_user_id, 'Transportation',     'expense', '#94a3b8', 'car',          12, 'Transportation'),
    (p_user_id, 'Utilities',          'expense', '#f59e0b', 'zap',          13, 'Utilities')
  on conflict do nothing;
$$;

revoke all on function public.seed_default_categories(uuid) from public, anon, authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    nullif(btrim(coalesce(new.raw_user_meta_data ->> 'display_name',
                          new.raw_user_meta_data ->> 'full_name', '')), '')
  )
  on conflict (id) do nothing;

  perform public.seed_default_categories(new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =============================================================================
-- Row Level Security
-- =============================================================================

alter table public.profiles             enable row level security;
alter table public.categories           enable row level security;
alter table public.accounts             enable row level security;
alter table public.transactions         enable row level security;
alter table public.reconciliation_notes enable row level security;
alter table public.budgets              enable row level security;
alter table public.legacy_imports       enable row level security;

create policy "own profile: select" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "own profile: update" on public.profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

do $$
declare
  t text;
begin
  foreach t in array array['categories', 'accounts', 'transactions', 'reconciliation_notes', 'budgets'] loop
    execute format($p$
      create policy "own rows" on public.%I
        for all to authenticated
        using (user_id = (select auth.uid()))
        with check (user_id = (select auth.uid()))
    $p$, t);
  end loop;
end;
$$;

-- Import history is read-only to clients; rows are written by the import RPC.
create policy "own imports: select" on public.legacy_imports
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own imports: insert" on public.legacy_imports
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "own imports: delete" on public.legacy_imports
  for delete to authenticated using (user_id = (select auth.uid()));

revoke all on all tables in schema public from anon;

-- =============================================================================
-- Derived views (security_invoker => caller's RLS applies)
-- =============================================================================

-- Every transaction with its running balance. The opening balance always sorts
-- first (as in the legacy app), then by date, then entry order.
-- Filter by account_id (partition key) and/or occurred_on freely: date filters
-- are applied after the window, so running_balance stays correct.
create view public.ledger_entries
with (security_invoker = true)
as
select
  t.id,
  t.user_id,
  t.account_id,
  t.occurred_on,
  t.payee,
  t.category_id,
  c.name  as category_name,
  c.color as category_color,
  c.icon  as category_icon,
  t.check_num,
  t.memo,
  t.amount,
  t.reconciled,
  t.is_opening_balance,
  t.created_at,
  t.updated_at,
  sum(t.amount) over w as running_balance,
  row_number()  over w as position
from public.transactions t
left join public.categories c on c.id = t.category_id
window w as (
  partition by t.account_id
  order by (not t.is_opening_balance), t.occurred_on, t.created_at, t.id
  rows between unbounded preceding and current row
);

create view public.account_summaries
with (security_invoker = true)
as
select
  a.*,
  coalesce(s.current_balance, 0)    as current_balance,
  coalesce(s.reconciled_balance, 0) as reconciled_balance,
  -- Same sign convention as the legacy "Outstanding" field: reconciled - current.
  coalesce(s.reconciled_balance, 0) - coalesce(s.current_balance, 0) as outstanding_total,
  coalesce(s.unreconciled_count, 0) as unreconciled_count,
  coalesce(s.transaction_count, 0)  as transaction_count,
  s.last_activity_on
from public.accounts a
left join lateral (
  select
    sum(t.amount)                                   as current_balance,
    sum(t.amount) filter (where t.reconciled)       as reconciled_balance,
    count(*) filter (where not t.reconciled)        as unreconciled_count,
    count(*) filter (where not t.is_opening_balance) as transaction_count,
    max(t.occurred_on) filter (where not t.is_opening_balance) as last_activity_on
  from public.transactions t
  where t.account_id = a.id
) s on true;

-- =============================================================================
-- Realtime: let every client see changes made from any other client.
-- =============================================================================

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table
      public.accounts, public.transactions, public.categories,
      public.budgets, public.reconciliation_notes;
  end if;
end;
$$;
