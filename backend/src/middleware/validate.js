import { HttpError } from '../errors.js';

/** Replaces `req.body` with the checked version, without unknown fields. */
export function validateBody(schema) {
  return (req, res, next) => {
    const result = schema.safeParse(req.body);
    if (!result.success) {
      const issue = result.error.issues[0];
      const field = issue.path.join('.') || 'body';
      throw new HttpError(400, 'invalid_request', `Check "${field}": ${issue.message}`);
    }
    req.body = result.data;
    next();
  };
}
