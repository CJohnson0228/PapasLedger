-- =============================================================================
-- LOCAL DEVELOPMENT SEED — runs on `supabase db reset`. Never used in prod.
--
--   demo@papasledger.local / papasledger
--
-- Two accounts with ~2 years of realistic activity, plus budgets, so every
-- screen and chart has something to show.
-- =============================================================================

do $$
declare
  v_uid      uuid := '11111111-1111-4111-8111-111111111111';
  v_checking uuid;
  v_savings  uuid;
  v_cat      record;
  d          date;
  cat        jsonb := '{}'::jsonb;
begin
  perform setseed(0.42);

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, email_change, email_change_token_new, recovery_token)
  values (
    '00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated',
    'demo@papasledger.local', extensions.crypt('papasledger', extensions.gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{"display_name":"Papa"}', now(), now(),
    '', '', '', '');

  insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (gen_random_uuid(), v_uid, v_uid::text,
          jsonb_build_object('sub', v_uid::text, 'email', 'demo@papasledger.local', 'email_verified', true),
          'email', now(), now(), now());

  update public.profiles set timezone = 'America/Chicago' where id = v_uid;

  for v_cat in select id, name from public.categories where user_id = v_uid loop
    cat := cat || jsonb_build_object(v_cat.name, v_cat.id);
  end loop;

  insert into public.accounts (user_id, name, kind, opening_balance, opening_date, color, sort_order)
  values (v_uid, 'Checking', 'checking', 2450.00, date '2025-01-01', '#3c70f0', 0)
  returning id into v_checking;

  insert into public.accounts (user_id, name, kind, opening_balance, opening_date, color, sort_order)
  values (v_uid, 'Savings', 'savings', 12000.00, date '2025-01-01', '#1fd67f', 1)
  returning id into v_savings;

  -- Monthly fixed items
  for d in select generate_series(date '2025-01-01', current_date, interval '1 month')::date loop
    insert into public.transactions (user_id, account_id, occurred_on, payee, category_id, amount, check_num)
    values
      (v_uid, v_checking, d + 2,  'Social Security',     (cat->>'Income')::uuid,        2140.00, null),
      (v_uid, v_checking, d + 3,  'First Federal Mortgage', (cat->>'Mortgage')::uuid,   -1185.40, null),
      (v_uid, v_checking, d + 9,  'City Utilities',      (cat->>'Utilities')::uuid,     -round((95 + random() * 80)::numeric, 2), null),
      (v_uid, v_checking, d + 12, 'State Farm',          (cat->>'Insurance')::uuid,     -164.22, null),
      (v_uid, v_checking, d + 14, 'USAF Retirement',     (cat->>'Income')::uuid,        1875.00, null),
      (v_uid, v_checking, d + 15, 'Transfer to Savings', (cat->>'Savings')::uuid,       -300.00, null),
      (v_uid, v_savings,  d + 15, 'Transfer from Checking', null,                        300.00, null),
      (v_uid, v_checking, d + 20, 'AT&T',                (cat->>'Utilities')::uuid,     -89.99, null),
      (v_uid, v_savings,  d + 27, 'Interest',            (cat->>'Income')::uuid,        round((12000 * 0.035 / 12)::numeric, 2), null);

    -- Weekly-ish groceries and fuel
    insert into public.transactions (user_id, account_id, occurred_on, payee, category_id, amount)
    select v_uid, v_checking, d + o,
           (array['Kroger', 'Walmart', 'Aldi'])[1 + floor(random() * 3)::int],
           (cat->>'Food')::uuid, -round((45 + random() * 110)::numeric, 2)
    from unnest(array[1, 8, 16, 23]) o
    where d + o <= current_date;

    insert into public.transactions (user_id, account_id, occurred_on, payee, category_id, amount)
    select v_uid, v_checking, d + o, (array['Shell', 'QuikTrip'])[1 + floor(random() * 2)::int],
           (cat->>'Transportation')::uuid, -round((35 + random() * 30)::numeric, 2)
    from unnest(array[5, 19]) o
    where d + o <= current_date;

    -- Occasional extras
    if random() < 0.6 then
      insert into public.transactions (user_id, account_id, occurred_on, payee, category_id, amount, check_num)
      values (v_uid, v_checking, d + 11, 'Dr. Patel', (cat->>'Medical/Healthcare')::uuid,
              -round((25 + random() * 160)::numeric, 2), (1000 + floor(random() * 400))::int::text);
    end if;
    if random() < 0.7 then
      insert into public.transactions (user_id, account_id, occurred_on, payee, category_id, amount)
      values (v_uid, v_checking, d + 18, (array['Cracker Barrel', 'Movie Tavern', 'Golf Club'])[1 + floor(random() * 3)::int],
              (cat->>'Entertainment')::uuid, -round((20 + random() * 70)::numeric, 2));
    end if;
    if random() < 0.5 then
      insert into public.transactions (user_id, account_id, occurred_on, payee, category_id, amount)
      values (v_uid, v_checking, d + 24, (array['Home Depot', 'Amazon', 'Bass Pro'])[1 + floor(random() * 3)::int],
              (cat->>'Personal Spending')::uuid, -round((15 + random() * 140)::numeric, 2));
    end if;
  end loop;

  -- Drop anything generated past today (month offsets can overshoot).
  delete from public.transactions where user_id = v_uid and occurred_on > current_date;

  -- Everything older than ~5 weeks has cleared the bank.
  update public.transactions set reconciled = true
  where user_id = v_uid and occurred_on < current_date - 35 and not is_opening_balance;

  insert into public.reconciliation_notes (user_id, account_id, noted_on, checkbook_balance, outstanding_total, bank_balance)
  values (v_uid, v_checking, current_date - 34, 3120.55, -142.10, 2978.45),
         (v_uid, v_checking, current_date - 64, 2988.10, -60.00, 2930.10);

  -- User-wide budgets
  insert into public.budgets (user_id, category_id, account_id, amount) values
    (v_uid, (cat->>'Food')::uuid,               null, 550),
    (v_uid, (cat->>'Transportation')::uuid,     null, 140),
    (v_uid, (cat->>'Entertainment')::uuid,      null, 80),
    (v_uid, (cat->>'Utilities')::uuid,          null, 300),
    (v_uid, (cat->>'Medical/Healthcare')::uuid, null, 150),
    (v_uid, (cat->>'Personal Spending')::uuid,  null, 100);

  -- An account-scoped budget
  insert into public.budgets (user_id, category_id, account_id, amount)
  values (v_uid, (cat->>'Food')::uuid, v_checking, 500);
end;
$$;
