import { z } from 'zod';

const schema = z.object({
  GEMINI_API_KEY: z.string().min(1),
  GEMINI_MODEL: z.string().min(1).default('gemini-3.5-flash-lite'),
  GEMINI_BACKUP_MODEL: z.string().min(1).default('gemini-helium'),
  SUPABASE_URL: z.url(),
  // The publishable key is easily copied by mistake, and fails only later.
  SUPABASE_SECRET_KEY: z.string().min(1).refine((key) => !key.startsWith('sb_publishable_')),
  PORT: z.coerce.number().int().positive().default(8080),
  LOG_LEVEL: z.enum(['debug', 'info', 'warn', 'error', 'silent']).default('info'),
  FREE_MONTHLY_AI_CALLS: z.coerce.number().int().nonnegative().default(10),
  PRO_MONTHLY_AI_CALLS: z.coerce.number().int().nonnegative().default(500),
  TRUST_PROXY_HOPS: z.coerce.number().int().nonnegative().default(0),
  CORS_ORIGINS: z.string().default(''),
});

export function loadConfig(env) {
  // An empty line in .env means "not set".
  const given = Object.fromEntries(Object.entries(env).filter(([, value]) => value !== ''));
  const result = schema.safeParse(given);
  if (!result.success) {
    // Names only: the values may be secrets.
    const names = [...new Set(result.error.issues.map((issue) => issue.path[0]))];
    throw new Error(`Missing or invalid settings: ${names.join(', ')}. See .env.example.`);
  }
  const values = result.data;
  return {
    geminiApiKey: values.GEMINI_API_KEY,
    geminiModels: [values.GEMINI_MODEL, values.GEMINI_BACKUP_MODEL],
    supabaseUrl: values.SUPABASE_URL,
    supabaseSecretKey: values.SUPABASE_SECRET_KEY,
    port: values.PORT,
    logLevel: values.LOG_LEVEL,
    monthlyCalls: { free: values.FREE_MONTHLY_AI_CALLS, pro: values.PRO_MONTHLY_AI_CALLS },
    trustProxyHops: values.TRUST_PROXY_HOPS,
    corsOrigins: values.CORS_ORIGINS.split(',').map((s) => s.trim()).filter(Boolean),
  };
}
