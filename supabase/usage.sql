-- Run in the Supabase SQL editor after schema.sql. Safe to run more than once.
--
-- Lets the backend count AI calls. Checking and counting in one statement
-- means that requests sent at the same moment cannot pass the limit together.

-- When a paid plan ends. Null with plan 'pro' means that it does not end. The
-- backend writes this, so a missed message cannot leave a plan on forever.
alter table public.profiles add column if not exists pro_until timestamptz;

create or replace function public.use_ai_call(
  p_user uuid, p_free_limit int, p_pro_limit int
)
returns table (allowed boolean, used int, call_limit int)
language plpgsql
set search_path = ''
as $$
declare
  v_month constant date := date_trunc('month', now() at time zone 'utc');
  v_limit int;
  v_used int;
begin
  select case when p.plan = 'pro' and coalesce(p.pro_until > now(), true)
      then p_pro_limit else p_free_limit end
    into v_limit from public.profiles p where p.id = p_user;
  v_limit := coalesce(v_limit, p_free_limit);

  insert into public.usage (user_id, month) values (p_user, v_month)
    on conflict do nothing;
  update public.usage u set ai_calls = u.ai_calls + 1
    where u.user_id = p_user and u.month = v_month and u.ai_calls < v_limit
    returning u.ai_calls into v_used;

  return query select v_used is not null, coalesce(v_used, v_limit), v_limit;
end;
$$;

-- For a call that the AI did not answer.
create or replace function public.return_ai_call(p_user uuid)
returns void
language sql
set search_path = ''
as $$
  update public.usage set ai_calls = ai_calls - 1
    where user_id = p_user and ai_calls > 0
      and month = date_trunc('month', now() at time zone 'utc')::date;
$$;

-- Users must not be able to call these: only the backend's key may.
revoke all on function public.use_ai_call(uuid, int, int)
  from public, anon, authenticated;
revoke all on function public.return_ai_call(uuid)
  from public, anon, authenticated;
grant execute on function public.use_ai_call(uuid, int, int) to service_role;
grant execute on function public.return_ai_call(uuid) to service_role;

notify pgrst, 'reload schema';
