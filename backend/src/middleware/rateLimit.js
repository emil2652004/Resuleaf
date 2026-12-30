import { ipKeyGenerator, rateLimit } from 'express-rate-limit';

import { HttpError } from '../errors.js';

function limiter(limit, keyGenerator) {
  return rateLimit({
    windowMs: 60_000,
    limit,
    keyGenerator,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    handler: (req, res, next) =>
      next(new HttpError(429, 'rate_limited', 'Too many requests. Wait a minute and try again.')),
  });
}

// Counts are kept in memory, so each running copy of the server has its own.

export const limitByIp = (perMinute) => limiter(perMinute, (req) => ipKeyGenerator(req.ip));

/** Goes after `requireUser`. */
export const limitByUser = (perMinute) => limiter(perMinute, (req) => req.user.id);
