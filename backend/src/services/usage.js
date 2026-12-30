import { HttpError } from '../errors.js';

/** Counts AI calls with the functions in supabase/usage.sql. */
export function createUsage(supabase, monthlyCalls) {
  return {
    /** Takes one call from this month's allowance, or refuses. */
    async take(userId) {
      const { data, error } = await supabase.rpc('use_ai_call', {
        p_user: userId,
        p_free_limit: monthlyCalls.free,
        p_pro_limit: monthlyCalls.pro,
      }).single();
      // The account was deleted, but its token has not expired yet.
      if (error?.code === '23503') throw new HttpError(401, 'unauthorized', 'Sign in again.');
      if (error) throw Object.assign(new Error('usage'), { code: error.code });
      if (!data.allowed) {
        throw new HttpError(402, 'limit_reached',
          `You have used all ${data.call_limit} AI uses for this month.`);
      }
      return { used: data.used, limit: data.call_limit };
    },

    /** Gives a call back after the AI failed. */
    async giveBack(userId) {
      const { error } = await supabase.rpc('return_ai_call', { p_user: userId });
      if (error) throw Object.assign(new Error('usage'), { code: error.code });
    },
  };
}

/** Runs [action] as one counted AI call and adds the new count to its answer. */
export function counted({ usage, logger }) {
  return async (userId, action) => {
    const count = await usage.take(userId);
    try {
      return { ...(await action()), usage: count };
    } catch (error) {
      await usage.giveBack(userId)
        .catch(({ code }) => logger.error({ code }, 'could not give a call back'));
      throw error;
    }
  };
}
