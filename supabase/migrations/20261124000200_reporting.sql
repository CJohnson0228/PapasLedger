-- =============================================================================
-- Reporting RPCs — the single source of truth for every chart and budget
-- number shown by Desktop, Web and Mobile.
--
-- Conventions:
--   * All functions are SECURITY INVOKER: RLS on the base tables scopes them to
--     the caller. They additionally filter on auth.uid() for index usage.
--   * p_account_ids = NULL means "all of my accounts" (the user-wide view);
--     pass a one-element array for a single-account view.
--   * Opening-balance rows are excluded from cash-flow / spending figures
--     (they're not income), but included in balances.
--   * Buckets: 'day' | 'week' | 'month' | 'year'. Each row's `bucket` is the
--     period's first day.
-- =============================================================================

create or replace function public._bucket_interval(p_bucket text)
returns interval
language sql
immutable
set search_path = ''
as $$
  select case p_bucket
    when 'day'   then interval '1 day'
    when 'week'  then interval '1 week'
    when 'month' then interval '1 month'
    when 'year'  then interval '1 year'
    else null
  end;
$$;

create or replace function public._check_bucket(p_bucket text)
returns void
language plpgsql
immutable
set search_path = ''
as $$
begin
  if public._bucket_interval(p_bucket) is null then
    raise exception 'Invalid bucket "%": expected day, week, month or year', p_bucket
      using errcode = 'invalid_parameter_value';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Balance over time (per account). Client sums accounts for net worth.
-- `balance` is the balance at the END of the bucket (clamped to p_to);
-- NULL for buckets that end before the account was opened.
-- ---------------------------------------------------------------------------
create or replace function public.report_balance_history(
  p_from        date,
  p_to          date,
  p_bucket      text   default 'month',
  p_account_ids uuid[] default null
)
returns table (bucket date, account_id uuid, balance numeric)
language plpgsql
stable
set search_path = ''
as $$
begin
  perform public._check_bucket(p_bucket);
  return query
  with accts as (
    select a.id, a.opening_date
    from public.accounts a
    where a.user_id = auth.uid()
      and (p_account_ids is null or a.id = any (p_account_ids))
  ),
  buckets as (
    select gs::date as b_start,
           least((gs + public._bucket_interval(p_bucket) - interval '1 day')::date, p_to) as b_end
    from generate_series(date_trunc(p_bucket, p_from::timestamp),
                         p_to::timestamp,
                         public._bucket_interval(p_bucket)) gs
  )
  select b.b_start,
         a.id,
         case when b.b_end < a.opening_date then null
              else (select coalesce(sum(t.amount), 0)
                    from public.transactions t
                    where t.account_id = a.id and t.occurred_on <= b.b_end)
         end
  from buckets b
  cross join accts a
  order by 1, 2;
end;
$$;

-- ---------------------------------------------------------------------------
-- Income vs spending per bucket. Empty buckets are returned as zeros so the
-- chart's x-axis is continuous.
-- ---------------------------------------------------------------------------
create or replace function public.report_cashflow(
  p_from        date,
  p_to          date,
  p_bucket      text   default 'month',
  p_account_ids uuid[] default null
)
returns table (bucket date, inflow numeric, outflow numeric, net numeric)
language plpgsql
stable
set search_path = ''
as $$
begin
  perform public._check_bucket(p_bucket);
  return query
  with buckets as (
    select gs::date as b_start
    from generate_series(date_trunc(p_bucket, p_from::timestamp),
                         p_to::timestamp,
                         public._bucket_interval(p_bucket)) gs
  ),
  agg as (
    select date_trunc(p_bucket, t.occurred_on::timestamp)::date as b_start,
           sum(t.amount) filter (where t.amount > 0)  as inflow,
           -sum(t.amount) filter (where t.amount < 0) as outflow
    from public.transactions t
    where t.user_id = auth.uid()
      and not t.is_opening_balance
      and t.occurred_on between p_from and p_to
      and (p_account_ids is null or t.account_id = any (p_account_ids))
    group by 1
  )
  select b.b_start,
         coalesce(a.inflow, 0),
         coalesce(a.outflow, 0),
         coalesce(a.inflow, 0) - coalesce(a.outflow, 0)
  from buckets b
  left join agg a using (b_start)
  order by 1;
end;
$$;

-- ---------------------------------------------------------------------------
-- Totals by category over a date range. category_id NULL = Uncategorized.
--   spent    = gross money out in that category
--   received = gross money in
-- ---------------------------------------------------------------------------
create or replace function public.report_category_totals(
  p_from        date,
  p_to          date,
  p_account_ids uuid[] default null
)
returns table (
  category_id uuid, name text, color text, icon text, kind public.category_kind,
  spent numeric, received numeric, tx_count bigint
)
language sql
stable
set search_path = ''
as $$
  select t.category_id,
         coalesce(c.name, 'Uncategorized'),
         coalesce(c.color, '#5c5b64'),
         coalesce(c.icon, 'circle-help'),
         c.kind,
         coalesce(-sum(t.amount) filter (where t.amount < 0), 0),
         coalesce(sum(t.amount) filter (where t.amount > 0), 0),
         count(*)
  from public.transactions t
  left join public.categories c on c.id = t.category_id
  where t.user_id = auth.uid()
    and not t.is_opening_balance
    and t.occurred_on between p_from and p_to
    and (p_account_ids is null or t.account_id = any (p_account_ids))
  group by t.category_id, c.name, c.color, c.icon, c.kind
  order by 6 desc nulls last, 2;
$$;

-- ---------------------------------------------------------------------------
-- Budget vs actual for one month.
--   p_account_id NULL     -> user-wide budgets, spending from ALL accounts
--   p_account_id NOT NULL -> that account's budgets, spending in that account
-- spent = net outflow in the category (refunds reduce it), floored at 0.
-- ---------------------------------------------------------------------------
create or replace function public.report_budget_status(
  p_month      date,
  p_account_id uuid default null
)
returns table (
  budget_id uuid, category_id uuid, name text, color text, icon text,
  budgeted numeric, spent numeric, remaining numeric, pct numeric
)
language sql
stable
set search_path = ''
as $$
  with bounds as (
    select date_trunc('month', p_month::timestamp)::date as m_start,
           (date_trunc('month', p_month::timestamp) + interval '1 month - 1 day')::date as m_end
  ),
  spend as (
    select t.category_id, greatest(-sum(t.amount), 0) as spent
    from public.transactions t, bounds b
    where t.user_id = auth.uid()
      and not t.is_opening_balance
      and t.category_id is not null
      and t.occurred_on between b.m_start and b.m_end
      and (p_account_id is null or t.account_id = p_account_id)
    group by t.category_id
  )
  select bu.id,
         bu.category_id,
         c.name,
         c.color,
         c.icon,
         bu.amount,
         coalesce(s.spent, 0),
         bu.amount - coalesce(s.spent, 0),
         case when bu.amount > 0 then round(coalesce(s.spent, 0) / bu.amount * 100, 1) end
  from public.budgets bu
  join public.categories c on c.id = bu.category_id
  left join spend s on s.category_id = bu.category_id
  where bu.user_id = auth.uid()
    and bu.account_id is not distinct from p_account_id
  order by c.sort_order, c.name;
$$;

-- ---------------------------------------------------------------------------
-- Months that contain entries for an account (drives the Year/Month tabs).
-- ---------------------------------------------------------------------------
create or replace function public.ledger_months(p_account_id uuid)
returns table (month date, entry_count bigint)
language sql
stable
set search_path = ''
as $$
  select date_trunc('month', t.occurred_on::timestamp)::date, count(*)
  from public.transactions t
  where t.account_id = p_account_id and t.user_id = auth.uid()
  group by 1
  order by 1;
$$;

-- ---------------------------------------------------------------------------
-- Payee autocomplete: most recent use of each matching payee, with the
-- category/amount used last time so the form can pre-fill them.
-- ---------------------------------------------------------------------------
create or replace function public.payee_suggestions(p_query text default '', p_limit int default 8)
returns table (payee text, category_id uuid, amount numeric, last_used date, uses bigint)
language sql
stable
set search_path = ''
as $$
  with matches as (
    select t.payee, t.category_id, t.amount, t.occurred_on,
           row_number() over (partition by lower(t.payee) order by t.occurred_on desc, t.created_at desc) as rn,
           count(*)     over (partition by lower(t.payee)) as uses
    from public.transactions t
    where t.user_id = auth.uid()
      and not t.is_opening_balance
      and t.payee <> ''
      and t.payee ilike '%' || replace(replace(coalesce(p_query, ''), '%', '\%'), '_', '\_') || '%'
  )
  select payee, category_id, amount, occurred_on, uses
  from matches
  where rn = 1
  order by (lower(payee) like lower(coalesce(p_query, '')) || '%') desc, uses desc, occurred_on desc
  limit least(greatest(p_limit, 1), 25);
$$;

revoke execute on function
  public.report_balance_history(date, date, text, uuid[]),
  public.report_cashflow(date, date, text, uuid[]),
  public.report_category_totals(date, date, uuid[]),
  public.report_budget_status(date, uuid),
  public.ledger_months(uuid),
  public.payee_suggestions(text, int)
from anon;
