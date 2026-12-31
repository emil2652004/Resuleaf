import 'dotenv/config';

import { createClient } from '@supabase/supabase-js';
import { pino } from 'pino';

import { createApp } from './app.js';
import { loadConfig } from './config.js';
import { supabaseTokenVerifier } from './middleware/auth.js';
import { createBilling } from './services/billing.js';
import { createGemini } from './services/gemini.js';
import { createUsage } from './services/usage.js';

let config;
try {
  config = loadConfig(process.env);
} catch (error) {
  console.error(error.message);
  process.exit(1);
}

const logger = pino({ level: config.logLevel });
const supabase = createClient(config.supabaseUrl, config.supabaseSecretKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

const server = createApp({
  verifyToken: supabaseTokenVerifier(supabase),
  usage: createUsage(supabase, config.monthlyCalls),
  generate: createGemini({ apiKey: config.geminiApiKey, models: config.geminiModels }),
  billing: config.revenueCat && createBilling({
    supabase, monthlyCalls: config.monthlyCalls, ...config.revenueCat,
  }),
  webhookSecret: config.revenueCat?.webhookSecret,
  logger,
  fileReads: config.fileReads,
  corsOrigins: config.corsOrigins,
  trustProxyHops: config.trustProxyHops,
}).listen(config.port, (error) => {
  if (error) {
    logger.fatal({ code: error.code }, 'could not start');
    process.exit(1);
  }
  logger.info({ port: config.port }, 'listening');
});

// Hosts send SIGTERM before replacing the server: finish what is running.
for (const signal of ['SIGTERM', 'SIGINT']) {
  process.once(signal, () => server.close(() => process.exit(0)));
}
