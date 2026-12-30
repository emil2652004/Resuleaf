import multer from 'multer';

import { HttpError } from '../errors.js';

export function notFound(req, res, next) {
  next(new HttpError(404, 'not_found', 'Not found.'));
}

function toHttpError(error) {
  if (error instanceof HttpError) return error;
  if (error instanceof multer.MulterError) {
    return error.code === 'LIMIT_FILE_SIZE'
      ? new HttpError(413, 'file_too_large', 'The file is too large. The limit is 5 MB.')
      : new HttpError(400, 'invalid_request', 'Send one PDF or DOCX file.');
  }
  if (error?.type === 'entity.too.large') {
    return new HttpError(413, 'too_large', 'The request is too large.');
  }
  // Malformed JSON or multipart, reported by the body parsers.
  if (error?.status >= 400 && error?.status < 500) {
    return new HttpError(400, 'invalid_request', 'The request could not be read.');
  }
  return new HttpError(500, 'internal', 'Something went wrong. Try again later.');
}

/**
 * What may be logged about an error. Messages are left out: those of the AI
 * and the parsers can quote the resume.
 */
export function describeError(error) {
  return {
    name: error?.name,
    code: error?.code,
    status: error?.status,
    at: String(error?.stack ?? '').split('\n').filter((line) => /^\s+at /.test(line)).slice(0, 5),
  };
}

export function errorHandler(logger) {
  // Express recognises error handlers by their four parameters.
  // eslint-disable-next-line no-unused-vars
  return (error, req, res, next) => {
    const answer = toHttpError(error);
    if (answer.status >= 500) {
      logger.error({ error: describeError(error.cause ?? error), code: answer.code }, 'request failed');
    }
    if (res.headersSent) return res.destroy();
    res.status(answer.status).json({ error: { code: answer.code, message: answer.message } });
  };
}
