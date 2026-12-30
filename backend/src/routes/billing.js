import { createHash, timingSafeEqual } from 'node:crypto';

import express, { Router } from 'express';

import { HttpError } from '../errors.js';

const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const MAX_USERS = 20;

/** For the signed-in user. Goes after `requireUser`. */
export function billingRoutes({ billing }) {
  return Router().post('/sync', async (req, res) => {
    if (!billing) throw new HttpError(503, 'billing_off', 'Payments are not set up.');
    const result = await billing.sync(req.user.id);
    if (!result) throw new HttpError(401, 'unauthorized', 'Sign in again.');
    res.json(result);
  });
}

const digest = (text) => createHash('sha256').update(text).digest();

/** The accounts an event is about. Other ids are RevenueCat's own. */
export function usersOf(event) {
  const ids = [event.app_user_id, event.original_app_user_id, event.aliases,
    event.transferred_from, event.transferred_to].flat();
  return [...new Set(ids.filter((id) => typeof id === 'string' && UUID.test(id)))].slice(0, MAX_USERS);
}

/**
 * RevenueCat reports here that something changed. The event only says whose
 * plan to look up, so repeated, late or reordered events do no harm.
 */
export function webhookRoutes({ billing, webhookSecret }) {
  const expected = digest(webhookSecret);
  const requireSecret = (req, res, next) => {
    // Hashed to equal lengths, which the constant-time comparison needs.
    if (!timingSafeEqual(digest(req.get('authorization') ?? ''), expected)) {
      throw new HttpError(401, 'unauthorized', 'Not allowed.');
    }
    next();
  };
  return Router().post('/revenuecat', requireSecret, express.json({ limit: '200kb' }), async (req, res) => {
    const event = req.body?.event;
    if (!event || typeof event !== 'object') {
      throw new HttpError(400, 'invalid_request', 'No event.');
    }
    // The ids in a test event are made up. An error makes RevenueCat retry.
    if (event.type !== 'TEST') await Promise.all(usersOf(event).map((id) => billing.sync(id)));
    res.json({ received: true });
  });
}
