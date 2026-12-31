import { Router } from 'express';
import multer from 'multer';

import { HttpError } from '../errors.js';
import { extractText, parseResume } from '../services/resumeParser.js';

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024, files: 1, fields: 0, parts: 1 },
});

/** What is wrong with a body that cannot be read is the sender's fault, not ours. */
const readUpload = (req, res, next) => upload.single('file')(req, res, (error) => {
  next(!error || error instanceof multer.MulterError
    ? error
    : Object.assign(new HttpError(400, 'invalid_request', 'Send one PDF or DOCX file.'), { cause: error }));
});

export function parseRoutes({ generate, runCounted, fileReads }) {
  return Router().post('/resume', readUpload, async (req, res) => {
    if (!req.file) throw new HttpError(400, 'invalid_request', 'Send one PDF or DOCX file.');
    // First, so that an unreadable file does not cost the user a call.
    const text = await extractText(req.file.buffer, fileReads);
    res.json(await runCounted(req.user.id, async () => ({
      resume: await parseResume(generate, text),
    })));
  });
}
