import { readFileSync } from 'node:fs';

import { PGlite } from '@electric-sql/pglite';
import { beforeAll, expect, test } from 'vitest';

const sql = (name) => readFileSync(new URL(`../../supabase/${name}`, import.meta.url), 'utf8');
const USER = '00000000-0000-4000-8000-000000000001';
const PRO = '00000000-0000-4000-8000-000000000002';
let db;

beforeAll(async () => {
  db = new PGlite();
  // Just enough of Supabase to run the scripts.
  await db.exec(`
    create role anon nologin;
    create role authenticated nologin;
    create role service_role nologin bypassrls;
    create schema auth;
    create table auth.users (id uuid primary key);
    create function auth.uid() returns uuid language sql stable as
      $$ select (nullif(current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid $$;
    grant usage on schema auth, public to anon, authenticated, service_role;`);
  for (const name of ['schema.sql', 'usage.sql', 'schema.sql', 'usage.sql']) await db.exec(sql(name));
  await db.exec(`insert into auth.users values ('${USER}'), ('${PRO}');
    update public.profiles set plan = 'pro' where id = '${PRO}';`);
}, 60_000);

const as = async (role, query) => {
  await db.exec(`set role ${role}`);
  try { return (await db.query(query)).rows; } finally { await db.exec('reset role'); }
};
const take = async (user) => (await as('service_role', `select * from public.use_ai_call('${user}', 2, 3)`))[0];

test('users cannot reach each other\'s rows', async () => {
  await db.exec(sql('tests/rls_test.sql'));
});

test('calls are counted up to the limit of the plan', async () => {
  expect(await take(USER)).toEqual({ allowed: true, used: 1, call_limit: 2 });
  expect(await take(USER)).toEqual({ allowed: true, used: 2, call_limit: 2 });
  expect(await take(USER)).toEqual({ allowed: false, used: 2, call_limit: 2 });
  await as('service_role', `select public.return_ai_call('${USER}')`);
  expect(await take(USER)).toMatchObject({ allowed: true, used: 2 });
  expect(await take(PRO)).toEqual({ allowed: true, used: 1, call_limit: 3 });
});

test('users cannot call the counting functions', async () => {
  for (const role of ['anon', 'authenticated']) {
    await expect(as(role, `select public.return_ai_call('${USER}')`)).rejects.toThrow(/permission denied/);
    await expect(as(role, `select public.use_ai_call('${USER}', 9, 9)`)).rejects.toThrow(/permission denied/);
  }
});

test('a deleted account is reported as such', async () => {
  await expect(take('00000000-0000-4000-8000-000000000009')).rejects.toMatchObject({ code: '23503' });
});

test('a paid plan ends on its end date', async () => {
  const until = (time) => db.exec(`update public.profiles set pro_until = ${time} where id = '${PRO}'`);
  await until("now() - interval '1 minute'");
  expect(await take(PRO)).toMatchObject({ call_limit: 2 });
  await until("now() + interval '1 day'");
  expect(await take(PRO)).toMatchObject({ allowed: true, call_limit: 3 });
});
