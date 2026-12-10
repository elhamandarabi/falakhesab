-- =====================================================================
--  Falak Hesab — UNDO Step 13 (SEC-2)
--  Puts back the Step 12 versions: two-step login no longer protects plan and payment
--  actions, and the super admin can again record payments with a password only.
--  SEC-1 protection stays. falak_aal2() is left in place (harmless).
-- =====================================================================
begin;
do $$
declare got text;
begin
  if to_regprocedure('public.falak_mfa_ok()') is null then raise exception 'STOP: two-step login (Step 5) is not installed. Nothing was changed.'; end if;
  select md5(replace(prosrc, E'\r', '')) into got from pg_proc where oid = 'public.falak_choose_free(uuid)'::regprocedure;
  if got is null or got not in ('30a376a1c238c6475bf6d2bca0007047', 'dd5deef7bce29b49f4b1db4323a73b7f') then
    raise exception 'STOP: falak_choose_free is not the Step 13 version (md5 %). Nothing was changed.', got; end if;
  select md5(replace(prosrc, E'\r', '')) into got from pg_proc where oid = 'public.falak_request_plan(uuid, text)'::regprocedure;
  if got is null or got not in ('59746cf2fb246d495e998a77d4b4a6b5', '4106df4ae4d383204d2ed51524c948a5') then
    raise exception 'STOP: falak_request_plan is not the Step 13 version (md5 %). Nothing was changed.', got; end if;
  select md5(replace(prosrc, E'\r', '')) into got from pg_proc where oid = 'public.falak_plan_state(uuid)'::regprocedure;
  if got is null or got not in ('0d70b8c79665a22cfa47f81bbec89ca8', '80e4e6f259c02b8d2d7789e7813c3690') then
    raise exception 'STOP: falak_plan_state is not the Step 13 version (md5 %). Nothing was changed.', got; end if;
  select md5(replace(prosrc, E'\r', '')) into got from pg_proc where oid = 'public.falak_mark_paid(uuid, text, integer, numeric, text, text)'::regprocedure;
  if got is null or got not in ('bf6857d24f8f00d016a5cff6f887ab81', '90114c57dca664c2d25d9b2ce33443a8') then
    raise exception 'STOP: falak_mark_paid is not the Step 13 version (md5 %). Nothing was changed.', got; end if;
  select md5(replace(prosrc, E'\r', '')) into got from pg_proc where oid = 'public.falak_admin_set(uuid, text, text)'::regprocedure;
  if got is null or got not in ('02a08478e35ed07e6805d4ee8fd148f9', '18b776e89190f8e12937d36a6b2ddd0d') then
    raise exception 'STOP: falak_admin_set is not the Step 13 version (md5 %). Nothing was changed.', got; end if;
end $$;

create or replace function public.falak_choose_free(bid uuid) returns void
language plpgsql security definer set search_path = public as $$
declare lim int;
begin
  if public.falak_role(bid) is null then raise exception 'Only the owner can change the plan.'; end if;   -- SEC-1: not a member of this business
  if public.falak_role(bid) <> 'owner' then raise exception 'Only the owner can change the plan.'; end if;
  select coalesce((value->'free'->>'users')::int, 1) into lim from public.app_config where key = 'plans';
  if lim > 0 and (select count(*) from public.members where business_id = bid) > lim then
    raise exception 'PLAN_USERS: The Free plan allows % user(s). Remove the other users first.', lim;
  end if;
  insert into public.subscriptions (business_id, plan) values (bid, 'free') on conflict (business_id) do nothing;
  update public.subscriptions set plan = 'free', complimentary = false, requested_plan = null, requested_at = null,
         note = 'Owner chose Free', updated_at = now() where business_id = bid;
  if exists (select 1 from information_schema.columns where table_schema='public' and table_name='businesses' and column_name='slug') then
    execute 'update public.businesses set slug = null where id = $1 and slug is not null' using bid;
  end if;
end $$;

create or replace function public.falak_request_plan(bid uuid, p text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if public.falak_role(bid) is null then raise exception 'Only the owner or an administrator can ask for a plan.'; end if;   -- SEC-1: not a member of this business
  if public.falak_role(bid) not in ('owner','admin') then raise exception 'Only the owner or an administrator can ask for a plan.'; end if;
  if p not in ('basic','pro') then raise exception 'Unknown plan'; end if;
  update public.subscriptions set requested_plan = p, requested_at = now(), updated_at = now() where business_id = bid;
end $$;

create or replace function public.falak_plan_state(bid uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare s public.subscriptions; cfg jsonb; st text; eff text; lim int;
begin
  if public.falak_role(bid) is null then return null; end if;
  select * into s from public.subscriptions where business_id = bid;
  select value into cfg from public.app_config where key = 'plans';
  if s.business_id is null then
    st := 'active'; eff := 'pro';
  elsif s.complimentary or s.plan = 'free' or (s.paid_until is not null and s.paid_until >= current_date) then
    st := 'active'; eff := s.plan;
  elsif s.trial_ends is not null and s.trial_ends > now() then
    st := 'trial'; eff := s.plan;
  else
    st := 'expired'; eff := s.plan;
  end if;
  lim := coalesce((cfg->eff->>'users')::int, 0);
  return jsonb_build_object(
    'plan', coalesce(s.plan, 'pro'), 'effective', eff, 'state', st,
    'trial_ends', s.trial_ends, 'paid_until', s.paid_until, 'complimentary', coalesce(s.complimentary, false),
    'requested_plan', s.requested_plan, 'requested_at', s.requested_at,
    'users_limit', lim,
    'users', (select count(*) from public.members m where m.business_id = bid),
    'super', public.falak_is_super());
end $$;

create or replace function public.falak_mark_paid(bid uuid, p text, m int, amt numeric, cur text, nt text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare s public.subscriptions; f date; u date;
begin
  if not public.falak_is_super() then raise exception 'Only the super admin can record payments.'; end if;
  if p not in ('basic','pro') or m < 1 or m > 36 then raise exception 'Choose Basic or Pro and 1 to 36 months.'; end if;
  insert into public.subscriptions (business_id, plan) values (bid, p) on conflict (business_id) do nothing;
  select * into s from public.subscriptions where business_id = bid;
  f := greatest(current_date, coalesce(s.paid_until + 1, current_date));
  u := (f + make_interval(months => m))::date - 1;
  update public.subscriptions set plan = p, paid_until = u, complimentary = false, requested_plan = null,
         requested_at = null, updated_at = now() where business_id = bid;
  insert into public.payments (business_id, plan, months, amount, currency, note, paid_from, paid_until, created_by)
  values (bid, p, m, amt, upper(nullif(cur, '')), nullif(nt, ''), f, u, public.falak_email());
  return jsonb_build_object('paid_from', f, 'paid_until', u);
end $$;

create or replace function public.falak_admin_set(bid uuid, action text, val text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.falak_is_super() then raise exception 'Only the super admin can change plans.'; end if;
  insert into public.subscriptions (business_id) values (bid) on conflict (business_id) do nothing;
  if action = 'extend_trial' then
    update public.subscriptions set trial_ends = greatest(coalesce(trial_ends, now()), now()) + make_interval(days => val::int),
           updated_at = now() where business_id = bid;
  elsif action = 'complimentary' then
    update public.subscriptions set complimentary = (val = 'true'), updated_at = now() where business_id = bid;
  elsif action = 'plan' and val in ('free','basic','pro') then
    update public.subscriptions set plan = val, updated_at = now() where business_id = bid;
  elsif action = 'end' then
    update public.subscriptions set complimentary = false, trial_ends = now(), paid_until = current_date - 1,
           updated_at = now() where business_id = bid;
  elsif action = 'note' then
    update public.subscriptions set note = val, updated_at = now() where business_id = bid;
  else
    raise exception 'Unknown action';
  end if;
end $$;

commit;
