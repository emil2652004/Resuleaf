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
  // Payments stay off until both are set.
  REVENUECAT_API_KEY: z.string().startsWith('sk_').optional(),
  REVENUECAT_WEBHOOK_SECRET: z.string().min(24).optional(),
  // "true" lets test purchases count. Never on the server of real users.
  REVENUECAT_ALLOW_SANDBOX: z.enum(['true', 'false']).default('false'),
  TRUST_PROXY_HOPS: z.coerce.number().int().nonnegative().default(0),
  MAX_FILE_READS: z.coerce.number().int().positive().default(4),
  FILE_READ_SECONDS: z.coerce.number().int().positive().max(60).default(15),
  CORS_ORIGINS: z.string().default(''),
}).refine((env) => !env.REVENUECAT_API_KEY === !env.REVENUECAT_WEBHOOK_SECRET, {
  path: ['REVENUECAT_API_KEY and REVENUECAT_WEBHOOK_SECRET'],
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
    revenueCat: values.REVENUECAT_API_KEY ? {
      apiKey: values.REVENUECAT_API_KEY,
      webhookSecret: values.REVENUECAT_WEBHOOK_SECRET,
      allowSandbox: values.REVENUECAT_ALLOW_SANDBOX === 'true',
    } : null,
    trustProxyHops: values.TRUST_PROXY_HOPS,
    fileReads: { maxRunning: values.MAX_FILE_READS, timeoutMs: values.FILE_READ_SECONDS * 1000 },
    corsOrigins: values.CORS_ORIGINS.split(',').map((s) => s.trim()).filter(Boolean),
  };
}
