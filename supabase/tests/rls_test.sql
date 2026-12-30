-- Checks that user A can never read or change user B's rows. Run after
-- schema.sql, in the SQL editor. It fails with an error if a check fails, and
-- rolls everything back either way.
-- Keeps schema.sql if both were pasted into one query: without this, the
-- rollback at the end would undo it too. Otherwise it only gives a warning.
commit;
begin;

insert into auth.users (id) values
  ('00000000-0000-4000-8000-00000000000a'),
  ('00000000-0000-4000-8000-00000000000b');

insert into public.resumes (id, user_id, title, data) values
  ('00000000-0000-4000-8000-0000000000b1',
   '00000000-0000-4000-8000-00000000000b', 'B resume', '{}');
insert into public.usage (user_id, ai_calls) values
  ('00000000-0000-4000-8000-00000000000b', 3);

-- From here on, act as user A.
set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}',
  true
);

do $$
declare
  a constant uuid := '00000000-0000-4000-8000-00000000000a';
  b constant uuid := '00000000-0000-4000-8000-00000000000b';
  b_resume constant uuid := '00000000-0000-4000-8000-0000000000b1';
  n int;
  statement text;
begin
  select count(*) into n from public.resumes where user_id = b;
  assert n = 0, 'A can read B''s resumes';
  select count(*) into n from public.profiles where id = b;
  assert n = 0, 'A can read B''s profile';
  select count(*) into n from public.usage where user_id = b;
  assert n = 0, 'A can read B''s usage';

  update public.resumes set title = 'taken', updated_at = now() + interval '1 day'
    where id = b_resume;
  get diagnostics n = row_count;
  assert n = 0, 'A can change B''s resume';
  delete from public.resumes where id = b_resume;
  get diagnostics n = row_count;
  assert n = 0, 'A can delete B''s resume';

  -- Each of these must be refused.
  foreach statement in array array[
    format('insert into public.resumes (user_id, data) values (%L, ''{}'')', b),
    format('insert into public.resumes (id, user_id, data) values (%L, %L, ''{}'')
            on conflict (id) do update set user_id = excluded.user_id', b_resume, a),
    'update public.profiles set plan = ''pro''',
    format('insert into public.usage (user_id) values (%L)', a),
    'update public.usage set ai_calls = 0'
  ] loop
    begin
      execute statement;
      raise exception 'allowed: %', statement;
    exception when insufficient_privilege then
      null;
    end;
  end loop;

  -- A's own rows work, and an older write does not replace a newer one.
  insert into public.resumes (id, user_id, title, data, updated_at) values
    ('00000000-0000-4000-8000-0000000000a1', a, 'new', '{}', '2026-02-01');
  update public.resumes set title = 'stale', updated_at = '2026-01-01'
    where user_id = a;
  select count(*) into n from public.resumes where title = 'new';
  assert n = 1, 'an older write replaced a newer one';
  select count(*) into n from public.profiles where id = a;
  assert n = 1, 'A has no profile';
end;
$$;

reset role;

do $$
begin
  assert (select title from public.resumes
          where id = '00000000-0000-4000-8000-0000000000b1') = 'B resume',
    'B''s resume changed';
end;
$$;

rollback;

select 'row-level security checks passed' as result;
