import request from 'supertest';
import { describe, expect, test, vi } from 'vitest';

import { loadConfig } from '../src/config.js';
import { HttpError } from '../src/errors.js';
import { createBilling, planOf } from '../src/services/billing.js';
import { testApp } from './helpers.js';

const now = new Date('2027-01-10T00:00:00Z');
const USER = '00000000-0000-4000-8000-000000000001';
const OTHER = '00000000-0000-4000-8000-000000000002';
const SECRET = 'a-long-random-webhook-secret';

const subscriber = ({ expires = '2027-02-01T00:00:00Z', grace = null, sandbox = false } = {}) => ({
  entitlements: { resuleaf_pro: { expires_date: expires, grace_period_expires_date: grace, product_identifier: 'pro_monthly' } },
  subscriptions: { pro_monthly: { is_sandbox: sandbox } },
});

describe('planOf', () => {
  const plan = (s, allowSandbox = false) => planOf(s, { allowSandbox, now });

  test('is pro only while the entitlement runs', () => {
    expect(plan(subscriber())).toEqual({ plan: 'pro', proUntil: '2027-02-01T00:00:00.000Z' });
    expect(plan(subscriber({ expires: '2027-01-09T00:00:00Z' })).plan).toBe('free');
    expect(plan(subscriber({ expires: null }))).toEqual({ plan: 'pro', proUntil: null });
    expect(plan(subscriber({ expires: 'nonsense' })).plan).toBe('free');
    expect(plan({ entitlements: {} }).plan).toBe('free');
    expect(plan({ entitlements: { other: { expires_date: null } } }).plan).toBe('free');
  });

  test('keeps pro during the grace period', () => {
    expect(plan(subscriber({ expires: '2027-01-09T00:00:00Z', grace: '2027-01-12T00:00:00Z' })))
      .toEqual({ plan: 'pro', proUntil: '2027-01-12T00:00:00.000Z' });
  });

  test('test purchases count only where allowed', () => {
    expect(plan(subscriber({ sandbox: true })).plan).toBe('free');
    expect(plan(subscriber({ sandbox: true }), true).plan).toBe('pro');
  });
});

describe('createBilling', () => {
  function setup({ upsertError = null, response = { ok: true, json: async () => ({ subscriber: subscriber({ expires: null }) }) } } = {}) {
    const upsert = vi.fn(async () => ({ error: upsertError }));
    const query = { select: () => query, eq: () => query, maybeSingle: async () => ({ data: { ai_calls: 4 }, error: null }) };
    const fetch = vi.fn(async () => response);
    const billing = createBilling({
      supabase: { from: (table) => (table === 'profiles' ? { upsert } : query) },
      monthlyCalls: { free: 10, pro: 500 }, apiKey: 'sk_x', allowSandbox: false, fetch,
    });
    return { billing, upsert, fetch };
  }

  test('asks RevenueCat and stores the answer', async () => {
    const { billing, upsert, fetch } = setup();
    expect(await billing.sync(USER)).toEqual({ plan: 'pro', usage: { used: 4, limit: 500 } });
    expect(fetch.mock.calls[0][0]).toBe(`https://api.revenuecat.com/v1/subscribers/${USER}`);
    expect(fetch.mock.calls[0][1].headers.Authorization).toBe('Bearer sk_x');
    expect(upsert).toHaveBeenCalledWith({ id: USER, plan: 'pro', pro_until: null });
  });

  test('changes nothing when RevenueCat does not answer', async () => {
    const { billing, upsert } = setup({ response: { ok: false, status: 500 } });
    await expect(billing.sync(USER)).rejects.toMatchObject({ code: 'billing_unavailable' });
    expect(upsert).not.toHaveBeenCalled();
  });

  test('a deleted account is not an error', async () => {
    expect(await setup({ upsertError: { code: '23503' } }).billing.sync(USER)).toBeNull();
  });
});

describe('routes', () => {
  function setup() {
    const billing = { sync: vi.fn(async () => ({ plan: 'pro', usage: { used: 0, limit: 500 } })) };
    return { billing, app: testApp({ billing, webhookSecret: SECRET }).app };
  }
  const hook = (app, event, secret = SECRET) => request(app)
    .post('/webhooks/revenuecat').set('Authorization', secret).send({ event });

  test('sync is for the signed-in user only', async () => {
    const { app, billing } = setup();
    expect((await request(app).post('/billing/sync')).status).toBe(401);
    const answer = await request(app).post('/billing/sync')
      .set('Authorization', 'Bearer good-1').send({ userId: OTHER, plan: 'pro' });
    expect(answer.body.plan).toBe('pro');
    expect(billing.sync.mock.calls).toEqual([['good-1']]);
  });

  test('says so when payments are off', async () => {
    const { app } = testApp();
    const answer = await request(app).post('/billing/sync').set('Authorization', 'Bearer good-1');
    expect(answer.body.error.code).toBe('billing_off');
    expect((await hook(app, { type: 'RENEWAL', app_user_id: USER })).status).toBe(401);
  });

  test('the webhook refuses a wrong secret', async () => {
    const { app, billing } = setup();
    for (const secret of ['', 'wrong', `${SECRET}x`, 'Bearer good-1']) {
      expect((await hook(app, { type: 'RENEWAL', app_user_id: USER }, secret)).status).toBe(401);
    }
    expect(billing.sync).not.toHaveBeenCalled();
  });

  test('the webhook looks up every account once', async () => {
    const { app, billing } = setup();
    const answer = await hook(app, {
      type: 'TRANSFER', app_user_id: USER, aliases: [USER, '$RCAnonymousID:abc'],
      transferred_from: [OTHER], transferred_to: [USER],
    });
    expect(answer.status).toBe(200);
    expect(billing.sync.mock.calls.map(([id]) => id).sort()).toEqual([USER, OTHER]);
  });

  test('test events pass, and a failure asks for a retry', async () => {
    const { app, billing } = setup();
    expect((await hook(app, { type: 'TEST', app_user_id: USER })).status).toBe(200);
    expect(billing.sync).not.toHaveBeenCalled();
    billing.sync.mockRejectedValue(new HttpError(503, 'billing_unavailable', 'x'));
    expect((await hook(app, { type: 'RENEWAL', app_user_id: USER })).status).toBe(503);
  });
});

test('payments need both settings, and an ordinary setup needs neither', () => {
  const env = { GEMINI_API_KEY: 'g', SUPABASE_URL: 'https://x.supabase.co', SUPABASE_SECRET_KEY: 's' };
  expect(loadConfig(env).revenueCat).toBeNull();
  expect(() => loadConfig({ ...env, REVENUECAT_API_KEY: 'sk_a' })).toThrow(/REVENUECAT/);
  expect(loadConfig({ ...env, REVENUECAT_API_KEY: 'sk_a', REVENUECAT_WEBHOOK_SECRET: SECRET }).revenueCat)
    .toEqual({ apiKey: 'sk_a', webhookSecret: SECRET, allowSandbox: false });
});
