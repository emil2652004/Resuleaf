-- Run in the Supabase SQL editor. Safe to run more than once.
--
-- The grants are explicit because the project may be set not to expose new
-- tables to the API automatically. Row-level security then limits each grant
-- to the user's own rows.

-- Resumes ---------------------------------------------------------------------

create table if not exists public.resumes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null default 'Untitled resume',
  data jsonb not null,
  template_index int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Set instead of removing the row, so that other devices learn about the
  -- deletion. The app empties `data` at the same time.
  deleted_at timestamptz
);

alter table public.resumes enable row level security;

drop policy if exists "own resumes: select" on public.resumes;
create policy "own resumes: select" on public.resumes
  for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists "own resumes: insert" on public.resumes;
create policy "own resumes: insert" on public.resumes
  for insert to authenticated with check ((select auth.uid()) = user_id);
drop policy if exists "own resumes: update" on public.resumes;
create policy "own resumes: update" on public.resumes
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
drop policy if exists "own resumes: delete" on public.resumes;
create policy "own resumes: delete" on public.resumes
  for delete to authenticated using ((select auth.uid()) = user_id);

create index if not exists resumes_user_idx
  on public.resumes(user_id, updated_at desc);

revoke all on public.resumes from anon, authenticated;
grant select, insert, update, delete on public.resumes
  to authenticated, service_role;

-- Last write wins: an older version never replaces a newer one, even when a
-- device that was offline uploads late.
create or replace function public.keep_newest_resume()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.updated_at < old.updated_at then
    return null;
  end if;
  return new;
end;
$$;

drop trigger if exists keep_newest on public.resumes;
create trigger keep_newest before update on public.resumes
  for each row execute function public.keep_newest_resume();

-- Profiles and usage ----------------------------------------------------------
--
-- Users may only read these. The backend writes them with the service-role
-- key, so nobody can give themselves a paid plan or reset their AI calls.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  plan text not null default 'free' check (plan in ('free', 'pro')),
  created_at timestamptz not null default now()
);

create table if not exists public.usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  -- The first day of the month.
  month date not null default date_trunc('month', now() at time zone 'utc'),
  ai_calls int not null default 0 check (ai_calls >= 0),
  primary key (user_id, month)
);

alter table public.profiles enable row level security;
alter table public.usage enable row level security;

drop policy if exists "own profile: select" on public.profiles;
create policy "own profile: select" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);
drop policy if exists "own usage: select" on public.usage;
create policy "own usage: select" on public.usage
  for select to authenticated using ((select auth.uid()) = user_id);

revoke all on public.profiles, public.usage from anon, authenticated;
grant select on public.profiles, public.usage to authenticated;
grant select, insert, update, delete on public.profiles, public.usage
  to service_role;

create or replace function public.create_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id) on conflict do nothing;
  return new;
end;
$$;

revoke all on function public.create_profile() from public, anon, authenticated;

drop trigger if exists create_profile on auth.users;
create trigger create_profile after insert on auth.users
  for each row execute function public.create_profile();

-- Accounts made before this script ran.
insert into public.profiles (id)
  select id from auth.users on conflict do nothing;

-- Tells the API about the tables now, in case its list is out of date.
notify pgrst, 'reload schema';
