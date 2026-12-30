import { HttpError } from '../errors.js';

/** The entitlement's identifier in RevenueCat. The app uses the same. */
const ENTITLEMENT = 'resuleaf_pro';
const TIMEOUT_MS = 10_000;

/** Whether [subscriber], from RevenueCat's API, has Pro now, and until when. */
export function planOf(subscriber, { allowSandbox, now = new Date() }) {
  const free = { plan: 'free', proUntil: null };
  const entitlement = subscriber.entitlements?.[ENTITLEMENT];
  if (!entitlement) return free;

  const product = entitlement.product_identifier;
  const purchase = subscriber.subscriptions?.[product]
    ?? subscriber.non_subscriptions?.[product]?.at(-1);
  if (purchase?.is_sandbox && !allowSandbox) return free;

  if (entitlement.expires_date === null) return { plan: 'pro', proUntil: null };
  // The store keeps access open for a while when a renewal cannot be charged.
  const ends = [entitlement.expires_date, entitlement.grace_period_expires_date]
    .map((date) => Date.parse(date ?? '')).filter(Number.isFinite);
  const end = Math.max(...ends);
  if (!(end > now.getTime())) return free;
  return { plan: 'pro', proUntil: new Date(end).toISOString() };
}

/** Keeps `profiles` in line with what RevenueCat says was paid for. */
export function createBilling({ supabase, monthlyCalls, apiKey, allowSandbox, fetch = globalThis.fetch }) {
  const unavailable = (cause) => Object.assign(
    new HttpError(503, 'billing_unavailable', 'Your plan could not be checked. Try again soon.'), { cause });
  const check = ({ error }) => {
    if (error) throw Object.assign(new Error('billing'), { code: error.code });
  };

  async function askRevenueCat(userId) {
    try {
      const response = await fetch(`https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(userId)}`, {
        headers: { Authorization: `Bearer ${apiKey}` },
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      if (!response.ok) throw Object.assign(new Error('status'), { status: response.status });
      const { subscriber } = await response.json();
      if (!subscriber) throw new Error('no subscriber');
      return subscriber;
    } catch (cause) {
      throw unavailable(cause);
    }
  }

  return {
    /** Returns the plan and this month's use, or null if the account is gone. */
    async sync(userId) {
      const { plan, proUntil } = planOf(await askRevenueCat(userId), { allowSandbox });
      const saved = await supabase.from('profiles').upsert({ id: userId, plan, pro_until: proUntil });
      if (saved.error?.code === '23503') return null;
      check(saved);

      const month = `${new Date().toISOString().slice(0, 7)}-01`;
      const row = await supabase.from('usage').select('ai_calls')
        .eq('user_id', userId).eq('month', month).maybeSingle();
      check(row);
      return { plan, usage: { used: row.data?.ai_calls ?? 0, limit: monthlyCalls[plan] } };
    },
  };
}
