-- Coaching: checklists, scripts and coaching notes. Admins only, and each sees only their own rows.
create table if not exists public.sc_coaching (
  id         uuid primary key default gen_random_uuid(),
  owner      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind       text not null check (kind in ('checklist','script','note')),
  title      text not null default '',
  body       text not null default '',
  person     text not null default '',
  day        date,
  done       jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists sc_coaching_owner_idx on public.sc_coaching (owner, kind);
alter table public.sc_coaching enable row level security;
drop policy if exists sc_coaching_admin_own on public.sc_coaching;
create policy sc_coaching_admin_own on public.sc_coaching for all to authenticated
  using (owner = auth.uid() and public.sc_is_admin())
  with check (owner = auth.uid() and public.sc_is_admin());
revoke all on public.sc_coaching from anon;
grant select, insert, update, delete on public.sc_coaching to authenticated;
notify pgrst, 'reload schema';
