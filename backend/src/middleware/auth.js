import { HttpError } from '../errors.js';

/** Sets `req.user` from the Supabase token, or refuses the request. */
export function requireUser(verifyToken) {
  return async (req, res, next) => {
    const [, token] = /^Bearer ([^\s]+)$/i.exec(req.get('authorization') ?? '') ?? [];
    const user = token ? await verifyToken(token) : null;
    if (!user) throw new HttpError(401, 'unauthorized', 'Sign in again.');
    req.user = user;
    next();
  };
}

/** Returns `{ id }` for the valid token of a signed-in user, otherwise null. */
export function supabaseTokenVerifier(supabase) {
  return async (token) => {
    let result;
    try {
      result = await supabase.auth.getClaims(token);
    } catch {
      return null; // Not a well-formed token.
    }
    if (result.error) {
      // Supabase being unreachable must not look like a bad token to the app.
      if (result.error.name === 'AuthRetryableFetchError') {
        throw new HttpError(503, 'unavailable', 'Sign-in could not be checked. Try again soon.');
      }
      return null;
    }
    const claims = result.data?.claims;
    // The project's own API keys are tokens too, with other roles.
    if (!claims?.sub || claims.role !== 'authenticated') return null;
    return { id: claims.sub };
  };
}
