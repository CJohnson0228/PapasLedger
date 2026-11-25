-- =============================================================================
-- Legacy backup import (Papa's Ledger 2022 Electron app)
--
-- See docs/legacy-backup-import.md for the file format and its quirks.
--
-- One RPC serves every client:
--
--   select public.import_legacy_backup(payload, 'papasledgerBackup...json',
--                                      'America/Chicago', p_dry_run => true);
--
-- p_dry_run => true  : performs the full import inside a subtransaction, builds
--                      the summary, then rolls it back. The preview is therefore
--                      produced by exactly the same code path as the real import.
-- p_dry_run => false : same, but commits (all-or-nothing).
--
-- Re-imports are REFUSED: if any account in the file was already imported
-- (matched by legacy id), nothing is written. Use undo_legacy_import() first.
-- =============================================================================

create or replace function public._try_uuid(p text)
returns uuid
language plpgsql
immutable
set search_path = ''
as $$
begin
  return p::uuid;
exception when others then
  return null;
end;
$$;

create or replace function public._try_numeric(p jsonb)
returns numeric
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p is null or jsonb_typeof(p) = 'null' then
    return null;
  elsif jsonb_typeof(p) = 'number' then
    return (p #>> '{}')::numeric;
  elsif jsonb_typeof(p) = 'string' then
    return nullif(btrim(p #>> '{}'), '')::numeric;
  end if;
  return null;
exception when others then
  return null;
end;
$$;

-- Legacy dates are stringified epoch-milliseconds ("1651234567890"), occasionally
-- a bare number. Convert to the calendar date in the user's timezone.
create or replace function public._legacy_date(p jsonb, p_tz text)
returns date
language plpgsql
stable
set search_path = ''
as $$
declare
  v_ms numeric;
begin
  v_ms := public._try_numeric(p);
  if v_ms is null or v_ms < 0 or v_ms > 32503680000000 then  -- before year 3000
    return null;
  end if;
  return (to_timestamp(v_ms / 1000.0) at time zone p_tz)::date;
end;
$$;

create or replace function public.import_legacy_backup(
  p_payload   jsonb,
  p_file_name text    default null,
  p_timezone  text    default null,
  p_dry_run   boolean default true
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_uid          uuid := auth.uid();
  v_tz           text;
  v_acct         jsonb;
  v_entry        jsonb;
  v_note         jsonb;
  v_idx          int;
  v_account_id   uuid;
  v_legacy_id    uuid;
  v_orig_name    text;
  v_name         text;
  v_suffix       int;
  v_open_entry   jsonb;
  v_open_amount  numeric;
  v_open_date    date;
  v_date         date;
  v_amount       numeric;
  v_cat_text     text;
  v_cat_id       uuid;
  v_tx_count     int;
  v_note_count   int;
  v_skipped      int;
  v_account_ids  uuid[] := '{}';
  v_used_names   text[] := '{}';
  v_used_legacy  uuid[] := '{}';
  v_conflicts    text[];
  v_warnings     jsonb := '[]'::jsonb;
  v_new_cats     jsonb := '[]'::jsonb;
  v_accounts_out jsonb := '[]'::jsonb;
  v_totals_tx    int := 0;
  v_totals_notes int := 0;
  v_summary      jsonb;
  v_import_id    uuid;
  v_ending       numeric;
  v_first        date;
  v_last         date;
  v_unrec        int;
begin
  if v_uid is null then
    raise exception 'You must be signed in to import a backup' using errcode = '28000';
  end if;

  -- ---- timezone --------------------------------------------------------
  v_tz := coalesce(nullif(btrim(p_timezone), ''),
                   (select p.timezone from public.profiles p where p.id = v_uid),
                   'UTC');
  if not exists (select 1 from pg_catalog.pg_timezone_names where name = v_tz) then
    raise exception 'Unknown timezone "%"', v_tz using errcode = 'invalid_parameter_value';
  end if;

  -- ---- structural validation (quirk 7: no file identification) ---------
  if p_payload is null or jsonb_typeof(p_payload) <> 'array' then
    raise exception 'This doesn''t look like a Papa''s Ledger backup: expected a list of accounts'
      using errcode = 'invalid_parameter_value';
  end if;
  if jsonb_array_length(p_payload) = 0 then
    raise exception 'This backup file contains no accounts' using errcode = 'invalid_parameter_value';
  end if;

  for v_idx in 0 .. jsonb_array_length(p_payload) - 1 loop
    v_acct := p_payload -> v_idx;
    if jsonb_typeof(v_acct) <> 'object'
       or jsonb_typeof(v_acct -> 'name') is distinct from 'string'
       or btrim(v_acct ->> 'name') = ''
       or jsonb_typeof(v_acct -> 'entries') is distinct from 'array' then
      raise exception 'This doesn''t look like a Papa''s Ledger backup: item % is not an account (needs a name and a list of entries)', v_idx + 1
        using errcode = 'invalid_parameter_value';
    end if;
    if v_acct ? 'notes' and jsonb_typeof(v_acct -> 'notes') not in ('array', 'null') then
      raise exception 'Account "%" has malformed register notes', v_acct ->> 'name'
        using errcode = 'invalid_parameter_value';
    end if;
  end loop;

  -- ---- refuse re-imports (quirk 8: legacy ids are opaque keys) ---------
  select array_agg(a.name order by a.name) into v_conflicts
  from public.accounts a
  join jsonb_array_elements(p_payload) e
    on a.legacy_id = public._try_uuid(e ->> 'id')
  where a.user_id = v_uid;

  if v_conflicts is not null then
    raise exception 'Already imported: %. Undo the earlier import first if you want to import this backup again.',
      array_to_string(v_conflicts, ', ')
      using errcode = 'unique_violation';
  end if;

  -- ---- import (inside a subtransaction so dry runs roll back) ----------
  begin
    for v_idx in 0 .. jsonb_array_length(p_payload) - 1 loop
      v_acct       := p_payload -> v_idx;
      v_orig_name  := left(btrim(v_acct ->> 'name'), 50);
      v_legacy_id  := public._try_uuid(v_acct ->> 'id');
      if v_legacy_id = any (v_used_legacy) then
        v_legacy_id := null;  -- hand-edited file with a repeated id
      end if;
      v_used_legacy := v_used_legacy || v_legacy_id;
      v_tx_count   := 0;
      v_note_count := 0;
      v_skipped    := 0;

      -- Unique name (quirk 9): dedupe within the file and against existing accounts.
      v_name := v_orig_name;
      v_suffix := 1;
      while lower(v_name) = any (v_used_names)
         or exists (select 1 from public.accounts a where a.user_id = v_uid and lower(a.name) = lower(v_name)) loop
        v_suffix := v_suffix + 1;
        v_name := v_orig_name || ' (' || v_suffix || ')';
      end loop;
      v_used_names := v_used_names || lower(v_name);
      if v_name <> v_orig_name then
        v_warnings := v_warnings || jsonb_build_object(
          'account', v_orig_name,
          'message', format('An account named "%s" already exists, so this one will be called "%s".', v_orig_name, v_name));
      end if;

      -- Opening balance (quirk 6): the sentinel entry duplicates openningBalance.
      select e into v_open_entry
      from jsonb_array_elements(v_acct -> 'entries') e
      where lower(btrim(e ->> 'payee')) in ('openning balance', 'opening balance')
      limit 1;

      v_open_amount := coalesce(public._try_numeric(v_acct -> 'openningBalance'),
                                public._try_numeric(v_open_entry -> 'amount'),
                                0);
      v_open_date := coalesce(
        public._legacy_date(v_open_entry -> 'date', v_tz),
        (select min(public._legacy_date(e -> 'date', v_tz))
           from jsonb_array_elements(v_acct -> 'entries') e),
        (now() at time zone v_tz)::date);

      insert into public.accounts (user_id, name, opening_balance, opening_date, legacy_id)
      values (v_uid, v_name, v_open_amount, v_open_date, v_legacy_id)
      returning id into v_account_id;
      v_account_ids := v_account_ids || v_account_id;

      update public.transactions
         set legacy_id = public._try_uuid(v_open_entry ->> 'id')
       where account_id = v_account_id and is_opening_balance;

      -- Entries
      for v_entry in select e from jsonb_array_elements(v_acct -> 'entries') e loop
        continue when v_entry is not distinct from v_open_entry;

        if jsonb_typeof(v_entry) <> 'object' then
          v_skipped := v_skipped + 1;
          continue;
        end if;

        v_amount := public._try_numeric(v_entry -> 'amount');        -- quirk 1
        v_date   := public._legacy_date(v_entry -> 'date', v_tz);    -- quirk 4
        if v_amount is null or v_date is null then
          v_skipped := v_skipped + 1;
          v_warnings := v_warnings || jsonb_build_object(
            'account', v_name,
            'message', format('Skipped an entry for "%s" with an unreadable %s.',
                              coalesce(nullif(btrim(v_entry ->> 'payee'), ''), '(no payee)'),
                              case when v_amount is null then 'amount' else 'date' end));
          continue;
        end if;

        -- Category (quirk 3): missing or " " => uncategorized.
        v_cat_text := nullif(btrim(coalesce(v_entry ->> 'category', '')), '');
        v_cat_id := null;
        if v_cat_text is not null then
          select c.id into v_cat_id
          from public.categories c
          where c.user_id = v_uid
            and (lower(c.legacy_name) = lower(v_cat_text) or lower(c.name) = lower(v_cat_text))
          order by (lower(c.legacy_name) = lower(v_cat_text)) desc nulls last
          limit 1;

          if v_cat_id is null then
            insert into public.categories (user_id, name, kind, legacy_name, sort_order)
            values (v_uid, left(v_cat_text, 60), 'expense', v_cat_text, 100)
            returning id into v_cat_id;
            v_new_cats := v_new_cats || to_jsonb(left(v_cat_text, 60));
          end if;
        end if;

        insert into public.transactions
          (user_id, account_id, occurred_on, payee, category_id, check_num, amount, reconciled, legacy_id)
        values (
          v_uid,
          v_account_id,
          v_date,
          left(coalesce(btrim(v_entry ->> 'payee'), ''), 120),
          v_cat_id,
          left(nullif(btrim(v_entry ->> 'checkNum'), ''), 20),          -- quirk 2
          round(v_amount, 2),
          case jsonb_typeof(v_entry -> 'reconcile')
            when 'boolean' then (v_entry ->> 'reconcile')::boolean
            when 'string'  then lower(btrim(v_entry ->> 'reconcile')) in ('true', '1', 'yes')
            else false
          end,
          public._try_uuid(v_entry ->> 'id'));
        v_tx_count := v_tx_count + 1;
      end loop;

      -- Register notes (no ids in the legacy format; Difference is recomputed).
      for v_note in select n from jsonb_array_elements(coalesce(v_acct -> 'notes', '[]'::jsonb)) n loop
        v_date := public._legacy_date(v_note -> 'date', v_tz);
        if jsonb_typeof(v_note) <> 'object'
           or v_date is null
           or public._try_numeric(v_note -> 'CB') is null
           or public._try_numeric(v_note -> 'BB') is null then
          v_warnings := v_warnings || jsonb_build_object(
            'account', v_name, 'message', 'Skipped an unreadable register note.');
          continue;
        end if;
        insert into public.reconciliation_notes
          (user_id, account_id, noted_on, checkbook_balance, outstanding_total, bank_balance)
        values (
          v_uid, v_account_id, v_date,
          round(public._try_numeric(v_note -> 'CB'), 2),
          round(coalesce(public._try_numeric(v_note -> 'outstanding'), 0), 2),
          round(public._try_numeric(v_note -> 'BB'), 2));
        v_note_count := v_note_count + 1;
      end loop;

      -- Per-account summary, computed from what was actually written (quirk 5:
      -- cached balances in the file are shown for comparison only).
      select sum(t.amount),
             min(t.occurred_on) filter (where not t.is_opening_balance),
             max(t.occurred_on) filter (where not t.is_opening_balance),
             count(*) filter (where not t.reconciled)
        into v_ending, v_first, v_last, v_unrec
      from public.transactions t
      where t.account_id = v_account_id;

      if public._try_numeric(v_acct -> 'currentBalance') is not null
         and round(public._try_numeric(v_acct -> 'currentBalance'), 2) <> v_ending then
        v_warnings := v_warnings || jsonb_build_object(
          'account', v_name,
          'message', format('The old app showed a balance of %s; recalculated from the entries it is %s. The recalculated value will be used.',
                            to_char(public._try_numeric(v_acct -> 'currentBalance'), 'FM$999,999,990.00'),
                            to_char(v_ending, 'FM$999,999,990.00')));
      end if;

      v_accounts_out := v_accounts_out || jsonb_build_object(
        'name',            v_name,
        'original_name',   v_orig_name,
        'legacy_id',       v_legacy_id,
        'opening_balance', v_open_amount,
        'opening_date',    v_open_date,
        'transactions',    v_tx_count,
        'notes',           v_note_count,
        'skipped',         v_skipped,
        'unreconciled',    v_unrec,
        'first_date',      v_first,
        'last_date',       v_last,
        'ending_balance',  v_ending,
        'file_balance',    public._try_numeric(v_acct -> 'currentBalance'));

      v_totals_tx    := v_totals_tx + v_tx_count;
      v_totals_notes := v_totals_notes + v_note_count;
    end loop;

    v_summary := jsonb_build_object(
      'dry_run',        p_dry_run,
      'file_name',      p_file_name,
      'timezone',       v_tz,
      'accounts',       v_accounts_out,
      'new_categories', v_new_cats,
      'warnings',       v_warnings,
      'totals', jsonb_build_object(
        'accounts',      jsonb_array_length(v_accounts_out),
        'transactions',  v_totals_tx,
        'notes',         v_totals_notes,
        'ending_balance', (select coalesce(sum((a ->> 'ending_balance')::numeric), 0)
                           from jsonb_array_elements(v_accounts_out) a)));

    insert into public.legacy_imports (user_id, file_name, payload, summary, account_ids)
    values (v_uid, p_file_name, p_payload, v_summary, v_account_ids)
    returning id into v_import_id;

    v_summary := v_summary || jsonb_build_object('import_id', v_import_id);

    if p_dry_run then
      raise exception using errcode = 'PLDRY', message = 'dry run';
    end if;
  exception
    when sqlstate 'PLDRY' then
      v_summary := v_summary - 'import_id';
  end;

  return v_summary;
end;
$$;

-- Removes every account created by one import (cascades to their entries,
-- notes and budgets). Categories created by the import are kept.
create or replace function public.undo_legacy_import(p_import_id uuid)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_ids uuid[];
  v_n   int;
begin
  select li.account_ids into v_ids
  from public.legacy_imports li
  where li.id = p_import_id and li.user_id = auth.uid();

  if v_ids is null then
    raise exception 'Import not found' using errcode = 'no_data_found';
  end if;

  delete from public.accounts a where a.id = any (v_ids) and a.user_id = auth.uid();
  get diagnostics v_n = row_count;
  delete from public.legacy_imports li where li.id = p_import_id;
  return v_n;
end;
$$;

revoke execute on function
  public.import_legacy_backup(jsonb, text, text, boolean),
  public.undo_legacy_import(uuid)
from anon;
