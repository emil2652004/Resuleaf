import cors from 'cors';
import express from 'express';
import helmet from 'helmet';

import { requireUser } from './middleware/auth.js';
import { errorHandler, notFound } from './middleware/errorHandler.js';
import { limitByIp, limitByUser } from './middleware/rateLimit.js';
import { requestLog } from './middleware/requestLog.js';
import { aiRoutes } from './routes/ai.js';
import { healthRoutes } from './routes/health.js';
import { parseRoutes } from './routes/parse.js';
import { counted } from './services/usage.js';
import { createWriter } from './services/writer.js';

/** Everything that reaches the outside world is passed in, so tests can fake it. */
export function createApp({
  verifyToken, usage, generate, logger,
  corsOrigins = [], trustProxyHops = 0, perMinute = { ip: 60, user: 10 },
}) {
  const app = express();
  app.set('trust proxy', trustProxyHops);
  app.use(requestLog(logger));
  app.use(helmet());
  app.use(cors({ origin: corsOrigins }));
  app.use(healthRoutes());

  // Nothing below runs, and no body is read, without a valid token.
  app.use(limitByIp(perMinute.ip), requireUser(verifyToken), limitByUser(perMinute.user));

  const runCounted = counted({ usage, logger });
  app.use('/ai', express.json({ limit: '200kb' }), aiRoutes({ writer: createWriter(generate), runCounted }));
  app.use('/parse', parseRoutes({ generate, runCounted }));

  app.use(notFound);
  app.use(errorHandler(logger));
  return app;
}
