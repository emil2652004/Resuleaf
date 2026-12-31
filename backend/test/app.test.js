import request from 'supertest';
import { expect, test } from 'vitest';

import { HttpError } from '../src/errors.js';
import { pdf, resume, testApp } from './helpers.js';

const JOB = 'We need a developer with Node.js, SQL and Kubernetes experience.';
const post = (app, path, body, token = 'good') =>
  request(app).post(path).set('Authorization', `Bearer ${token}`).send(body);

test('health needs no sign-in; everything else does', async () => {
  const { app, calls } = testApp();
  await request(app).get('/health').expect(200, { status: 'ok' });
  for (const path of ['/ai/improve-summary', '/ai/improve-bullets', '/ai/tailor', '/ai/ats-score', '/parse/resume', '/nope']) {
    await request(app).post(path).send({}).expect(401);
    await post(app, path, {}, 'bad').expect(401);
  }
  await request(app).post('/ai/tailor').set('Authorization', 'Basic good').expect(401);
  expect(calls).toHaveLength(0);
});

test('invalid bodies are refused before they cost a call', async () => {
  const { app, state } = testApp();
  const bad = [
    ['/ai/improve-summary', {}],
    ['/ai/improve-bullets', { description: '  ' }],
    ['/ai/improve-bullets', { description: 'x'.repeat(5001) }],
    ['/ai/improve-bullets', { description: 5 }],
    ['/ai/tailor', { resume: resume() }],
    ['/ai/ats-score', { resume: resume(), jobDescription: 'short' }],
  ];
  for (const [path, body] of bad) {
    const response = await post(app, path, body).expect(400);
    expect(response.body.error.code).toBe('invalid_request');
  }
  await request(app).post('/ai/tailor').set('Authorization', 'Bearer good')
    .set('Content-Type', 'application/json').send('{broken').expect(400);
  expect(state.used).toBe(0);
});

test('a body that is too large is refused', async () => {
  const { app } = testApp();
  await post(app, '/ai/improve-bullets', { description: 'x'.repeat(300_000) }).expect(413);
});

test('improve endpoints return a suggestion and the usage', async () => {
  const { app } = testApp({ answers: [{ summary: 'Better.' }, { bullets: ['• Built  it', '- Ran it'] }] });
  await post(app, '/ai/improve-summary', { summary: 'ok' })
    .expect(200, { suggestion: 'Better.', usage: { used: 1, limit: 10 } });
  await post(app, '/ai/improve-bullets', { description: 'did it' })
    .expect(200, { suggestion: 'Built it\nRan it', usage: { used: 2, limit: 10 } });
});

test('tailoring never presents a skill the resume lacks as the user\'s own', async () => {
  const { app } = testApp({
    answers: [{ summary: 'S', skills: ['SQL', 'Kubernetes', 'sql'], missingSkills: ['Node.js', 'Cobol'] }],
  });
  const { body } = await post(app, '/ai/tailor', { resume: resume(), jobDescription: JOB }).expect(200);
  expect(body.skills).toEqual(['SQL']);
  expect(body.missingSkills).toEqual(['Kubernetes']);
});

test('contact details are not sent to the AI for scoring', async () => {
  const { app, calls } = testApp({
    answers: [{ keywords: [{ keyword: 'SQL', required: true }], fixes: ['a', 'b', 'c', 'd', 'e', 'f'] }],
  });
  const { body } = await post(app, '/ai/ats-score', {
    resume: { ...resume(), name: 'Asha', email: 'asha@example.com' },
    contact: { email: 'asha@example.com', phone: '5550100' },
    jobDescription: JOB,
  }).expect(200);
  expect(body.score).toBe(100);
  expect(body.fixes).toHaveLength(5);
  expect(JSON.stringify(calls[0].data)).not.toMatch(/asha/i);
});

test('a failed AI call is given back, and the limit is enforced', async () => {
  const { app, state } = testApp({
    limit: 1,
    answers: [new HttpError(502, 'ai_failed', 'x'), { summary: 'ok' }],
  });
  await post(app, '/ai/improve-summary', { summary: 'a' }).expect(502);
  expect(state.used).toBe(0);
  await post(app, '/ai/improve-summary', { summary: 'a' }).expect(200);
  await post(app, '/ai/improve-summary', { summary: 'a' }).expect(402);
});

test('requests are limited per user and per IP', async () => {
  const { app } = testApp({ perMinute: { ip: 5, user: 2 } });
  await post(app, '/ai/tailor', {}, 'good1').expect(400);
  await post(app, '/ai/tailor', {}, 'good1').expect(400);
  await post(app, '/ai/tailor', {}, 'good1').expect(429);
  await post(app, '/ai/tailor', {}, 'good2').expect(400);
  await post(app, '/ai/tailor', {}, 'bad').expect(401);
  await post(app, '/ai/tailor', {}, 'bad').expect(429);
});

test('unexpected errors are generic, and logs hold no text or token', async () => {
  const { app, logs } = testApp({ answers: [new Error('SECRETTEXT leaked')] });
  const { body } = await post(app, '/ai/improve-summary', { summary: 'SECRETTEXT' }, 'goodTOKEN').expect(500);
  await post(app, '/ai/SECRETTEXT?q=SECRETTEXT', {}).expect(404);
  expect(body.error.code).toBe('internal');
  expect(logs.length).toBeGreaterThan(1);
  expect(JSON.stringify([body, logs])).not.toMatch(/SECRETTEXT|goodTOKEN/);
});

test('the AI sees job dates and awards, but not the custom section', async () => {
  const { app, calls } = testApp({ answers: [{ summary: 's', skills: ['Rust'], missingSkills: [] }] });
  const { body } = await post(app, '/ai/tailor', {
    resume: resume({
      experience: [{ company: 'Acme', role: 'Dev', location: 'PRIVATE', start: 'Jan 2022', end: 'Present', description: '' }],
      awards: [{ title: 'Rust prize', issuer: '', year: '2023', description: '' }],
      customText: 'PRIVATE',
    }),
    jobDescription: 'We are looking for a developer who knows Rust.',
  }).expect(200);
  // Known from the award alone.
  expect(body.skills).toEqual(['Rust']);
  expect(calls[0].data.resume.experience[0]).toMatchObject({ start: 'Jan 2022', end: 'Present' });
  expect(JSON.stringify(calls[0].data)).not.toContain('PRIVATE');
});

test('uploads: a PDF is parsed; other and oversized files are refused', async () => {
  const empty = { name: '', email: '', phone: '', location: '', linkedin: '', summary: '', education: [], experience: [], projects: [], certifications: [], languages: [], jobTitle: '', website: '', awards: [], volunteering: [], customTitle: '', customText: '' };
  const { app, calls, state } = testApp({ answers: [{ ...empty, name: 'Asha', skills: ['SQL', 'Go'] }] });
  const upload = (buffer, name) => request(app).post('/parse/resume')
    .set('Authorization', 'Bearer good').attach('file', buffer, name);

  const { body } = await upload(pdf('Asha Nair, backend developer, SQL and Go'), 'cv.pdf').expect(200);
  expect(body.resume).toMatchObject({ name: 'Asha', skills: 'SQL, Go' });
  expect(calls[0].data.documentText).toContain('Asha Nair, backend developer');

  await upload(Buffer.from('MZ not a pdf at all'), 'cv.pdf').expect(415);
  await upload(Buffer.from('%PDF-1.4 but broken'), 'cv.pdf').expect(422);
  await upload(Buffer.alloc(5 * 1024 * 1024 + 1), 'cv.pdf').expect(413);
  await request(app).post('/parse/resume').set('Authorization', 'Bearer good').expect(400);
  expect(state.used).toBe(1);
});
