-- MangaSpace: initial database schema and administrator authorization.
-- Run this in Supabase Dashboard -> SQL Editor -> New query.
-- First create the administrator in Authentication -> Users.
-- Then replace YOUR_AUTH_USER_UUID below with that user's ID and run the INSERT.

create extension if not exists pgcrypto;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.manga (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  cover_url text not null default '',
  genres text[] not null default '{}',
  chapter_count integer not null default 0 check (chapter_count >= 0),
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.admin_users enable row level security;
alter table public.manga enable row level security;

create or replace function public.is_mangaspace_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admin_users where user_id = auth.uid()
  );
$$;

revoke all on function public.is_mangaspace_admin() from public;
grant execute on function public.is_mangaspace_admin() to anon, authenticated;

grant select on public.manga to anon, authenticated;
grant insert, update, delete on public.manga to authenticated;

drop policy if exists "Anyone can read published manga" on public.manga;
create policy "Anyone can read published manga"
on public.manga for select
to anon, authenticated
using (is_published = true or public.is_mangaspace_admin());

drop policy if exists "Admins can insert manga" on public.manga;
create policy "Admins can insert manga"
on public.manga for insert
to authenticated
with check (public.is_mangaspace_admin());

drop policy if exists "Admins can update manga" on public.manga;
create policy "Admins can update manga"
on public.manga for update
to authenticated
using (public.is_mangaspace_admin())
with check (public.is_mangaspace_admin());

drop policy if exists "Admins can delete manga" on public.manga;
create policy "Admins can delete manga"
on public.manga for delete
to authenticated
using (public.is_mangaspace_admin());

-- After creating the Auth user, replace the UUID and run:
-- insert into public.admin_users (user_id)
-- values ('YOUR_AUTH_USER_UUID')
-- on conflict (user_id) do nothing;
