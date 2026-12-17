-- Activity tracker: one row per person per day, counts stored as jsonb keyed by metric.
-- Each person reads and writes only their own rows. Admins (sc_admins) can read everyone's.
create table if not exists public.sc_activity_log (
  id         uuid primary key default gen_random_uuid(),
  owner      uuid not null references auth.users(id) on delete cascade,
  day        date not null,
  metrics    jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (owner, day)
);
create index if not exists sc_activity_log_day_idx on public.sc_activity_log (day);
alter table public.sc_activity_log enable row level security;
drop policy if exists sc_activity_own on public.sc_activity_log;
create policy sc_activity_own on public.sc_activity_log for all to authenticated
  using (owner = auth.uid()) with check (owner = auth.uid());
drop policy if exists sc_activity_admin_read on public.sc_activity_log;
create policy sc_activity_admin_read on public.sc_activity_log for select to authenticated
  using (public.sc_is_admin());
revoke all on public.sc_activity_log from anon;
grant select, insert, update, delete on public.sc_activity_log to authenticated;

-- Admins pick whose numbers to look at.
create or replace function public.sc_activity_people()
returns table (user_id uuid, display_name text, email text)
language sql stable security definer set search_path = public as $$
  select p.user_id, p.display_name, p.email
  from public.sc_profiles p
  where public.sc_is_admin()
  order by coalesce(nullif(p.display_name, ''), p.email);
$$;
revoke execute on function public.sc_activity_people() from public, anon;
grant execute on function public.sc_activity_people() to authenticated;
