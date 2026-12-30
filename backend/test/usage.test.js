import { expect, test, vi } from 'vitest';

import { counted, createUsage } from '../src/services/usage.js';

const monthly = { free: 10, pro: 500 };
const supabaseWith = (result) => {
  const rpc = vi.fn(() => Object.assign(Promise.resolve(result), { single: async () => result }));
  return { rpc };
};

test('taking a call passes both limits and reports the count', async () => {
  const supabase = supabaseWith({ data: { allowed: true, used: 3, call_limit: 10 }, error: null });
  expect(await createUsage(supabase, monthly).take('u')).toEqual({ used: 3, limit: 10 });
  expect(supabase.rpc).toHaveBeenCalledWith('use_ai_call', { p_user: 'u', p_free_limit: 10, p_pro_limit: 500 });
});

test('a used-up allowance is refused with the limit of the plan', async () => {
  const supabase = supabaseWith({ data: { allowed: false, used: 500, call_limit: 500 }, error: null });
  await expect(createUsage(supabase, monthly).take('u'))
    .rejects.toMatchObject({ status: 402, code: 'limit_reached', message: expect.stringContaining('500') });
});

test('a deleted account must sign in again; other database errors allow nothing', async () => {
  const take = (code) => createUsage(supabaseWith({ data: null, error: { code, message: 'x' } }), monthly).take('u');
  await expect(take('23503')).rejects.toMatchObject({ status: 401 });
  await expect(take('57014')).rejects.toMatchObject({ code: '57014' });
});

test('the AI is not asked without an allowance', async () => {
  const usage = { take: async () => { throw new Error('none left'); }, giveBack: vi.fn() };
  const action = vi.fn();
  await expect(counted({ usage, logger: {} })('u', action)).rejects.toThrow('none left');
  expect(action).not.toHaveBeenCalled();
  expect(usage.giveBack).not.toHaveBeenCalled();
});

test('the user sees the AI\'s error even if the call cannot be given back', async () => {
  const logger = { error: vi.fn() };
  const usage = {
    take: async () => ({ used: 1, limit: 10 }),
    giveBack: async () => { throw Object.assign(new Error('private'), { code: 'X1' }); },
  };
  await expect(counted({ usage, logger })('u', async () => { throw new Error('ai'); })).rejects.toThrow('ai');
  expect(logger.error).toHaveBeenCalledWith({ code: 'X1' }, 'could not give a call back');
});
