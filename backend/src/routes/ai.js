import { Router } from 'express';

import { validateBody } from '../middleware/validate.js';
import {
  contactSchema, improveBulletsBody, improveSummaryBody, jobMatchBody,
} from '../schemas.js';

const atsBody = jobMatchBody.extend({ contact: contactSchema.prefault({}) });

export function aiRoutes({ writer, runCounted }) {
  const route = (action) => async (req, res) => {
    res.json(await runCounted(req.user.id, () => action(req.body)));
  };
  return Router()
    .post('/improve-summary', validateBody(improveSummaryBody), route(writer.improveSummary))
    .post('/improve-bullets', validateBody(improveBulletsBody), route(writer.improveBullets))
    .post('/tailor', validateBody(jobMatchBody), route(writer.tailor))
    .post('/ats-score', validateBody(atsBody), route(writer.atsScore));
}
