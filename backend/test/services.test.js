import { expect, test, vi } from 'vitest';
import { z } from 'zod';

import { loadConfig } from '../src/config.js';
import { supabaseTokenVerifier } from '../src/middleware/auth.js';
import { scoreResume } from '../src/services/atsScorer.js';
import { createGemini } from '../src/services/gemini.js';
import { mentions } from '../src/services/keywords.js';
import { detectType, extractText, unzippedSize } from '../src/services/resumeParser.js';
import { docx, pdf, resume } from './helpers.js';

test('keywords match as whole words', () => {
  expect(mentions('Uses C++ and Node.js', 'c++')).toBe(true);
  expect(mentions('Uses C++', 'C')).toBe(false);
  expect(mentions('JavaScript', 'Java')).toBe(false);
  expect(mentions('Java, SQL', 'java')).toBe(true);
  expect(mentions('problem-solving', 'Problem solving')).toBe(true);
  expect(mentions('Knows C#.', 'C#')).toBe(true);
  expect(mentions('x', '  ')).toBe(false);
});

const contact = { email: 'a@example.com', phone: '5550100' };
const jobDescription = 'Node.js and SQL needed, Docker is a plus';
const keywords = [
  { keyword: 'Node.js', required: true }, { keyword: 'SQL', required: true },
  { keyword: 'Docker', required: false }, { keyword: 'Blockchain', required: true },
];

test('the ATS score counts keywords, sections and format', () => {
  const good = scoreResume({ resume: resume(), contact, jobDescription, keywords });
  expect(good).toEqual({
    score: 88, matchedKeywords: ['Node.js', 'SQL'], missingKeywords: ['Docker'], warnings: [],
  });
  const nothing = scoreResume({
    resume: resume({ summary: '', skills: '', education: [], experience: [] }),
    contact: { email: '', phone: '' }, jobDescription, keywords,
  });
  expect(nothing.score).toBe(0);
  expect(nothing.warnings).toHaveLength(6);
});

test('no usable keywords gives no keyword points, not a crash', () => {
  const { score } = scoreResume({ resume: resume(), contact, jobDescription, keywords: [] });
  expect(score).toBe(40);
});

test('text is read from PDF and DOCX', async () => {
  const text = 'Asha Nair, backend developer from Kochi';
  expect(await extractText(pdf(text))).toContain(text);
  expect(await extractText(await docx(text))).toContain(text);
});

test('only a few files are read at once, and the places are freed', async () => {
  const file = pdf('Some text that is long enough to read');
  const results = await Promise.allSettled(Array.from({ length: 6 }, () => extractText(file)));
  const read = results.filter((r) => r.status === 'fulfilled').length;
  // Fewer than 4 if a process from the test before is still closing.
  expect(read).toBeGreaterThan(0);
  expect(read).toBeLessThanOrEqual(4);
  expect(results.filter((r) => r.reason?.status === 503)).toHaveLength(6 - read);
  await vi.waitFor(() => extractText(file), { timeout: 10_000 });
}, 30_000);

test('a small server can read fewer files at once', async () => {
  const file = pdf('Some text that is long enough to read');
  await vi.waitFor(() => extractText(file, { maxRunning: 1 }), { timeout: 10_000 });
  const results = await Promise.allSettled([1, 2, 3].map(() => extractText(file, { maxRunning: 1 })));
  expect(results.filter((r) => r.status === 'fulfilled').length).toBeLessThanOrEqual(1);
  expect(results.filter((r) => r.reason?.status === 503).length).toBeGreaterThanOrEqual(2);
}, 30_000);

test('hostile files are refused', async () => {
  const bomb = await docx('a'.repeat(60 * 1024 * 1024));
  expect(bomb.length).toBeLessThan(5 * 1024 * 1024);
  expect(unzippedSize(bomb)).toBeGreaterThan(50 * 1024 * 1024);
  await expect(extractText(bomb)).rejects.toMatchObject({ status: 422 });
  await expect(extractText(pdf('Some text that is long enough to read'), { timeoutMs: 1 }))
    .rejects.toMatchObject({ status: 422 });
  await expect(extractText(pdf('scan'))).rejects.toMatchObject({ status: 422 });
  expect(() => detectType(Buffer.from('PK\x03\x04 some other zip', 'latin1'))).toThrow('PDF or DOCX');
});

test('Gemini requests are not stored, and answers are checked', async () => {
  const create = vi.fn();
  const generate = createGemini({ models: ['m', 'backup'], client: { interactions: { create } } });
  const ask = () => generate({ instructions: 'Do it.', data: { a: 1 }, schema: z.object({ x: z.string() }) });

  create.mockResolvedValueOnce({ status: 'completed', output_text: '{"x":"y"}' });
  expect(await ask()).toEqual({ x: 'y' });
  expect(create.mock.calls[0][0]).toMatchObject({ model: 'm', store: false, input: '{"a":1}' });

  for (const answer of [
    { status: 'completed', output_text: '{"x":1}' },
    { status: 'completed', output_text: 'sorry' },
    { status: 'incomplete', output_text: '{"x":"y"}' },
  ]) {
    create.mockResolvedValueOnce(answer);
    await expect(ask()).rejects.toMatchObject({ status: 502 });
  }
  const busy = Object.assign(new Error('quota'), { status: 429 });
  create.mockRejectedValueOnce(busy).mockResolvedValueOnce({ status: 'completed', output_text: '{"x":"y"}' });
  expect(await ask()).toEqual({ x: 'y' });
  expect(create.mock.lastCall[0].model).toBe('backup');
  create.mockRejectedValueOnce(busy).mockRejectedValueOnce(busy);
  await expect(ask()).rejects.toMatchObject({ status: 503 });
  const before = create.mock.calls.length;
  create.mockRejectedValueOnce(Object.assign(new Error('t'), { name: 'RequestTimeoutError' }));
  await expect(ask()).rejects.toMatchObject({ status: 504 });
  expect(create.mock.calls.length).toBe(before + 1);
});

test('only tokens of signed-in users are accepted', async () => {
  const verify = (answer) => supabaseTokenVerifier({ auth: { getClaims: answer } })('t');
  const claims = (c) => async () => ({ data: { claims: c }, error: null });
  expect(await verify(claims({ sub: 'u', role: 'authenticated' }))).toEqual({ id: 'u' });
  expect(await verify(claims({ sub: 'u', role: 'anon' }))).toBeNull();
  expect(await verify(claims({ role: 'service_role' }))).toBeNull();
  expect(await verify(async () => ({ data: null, error: { name: 'AuthInvalidJwtError' } }))).toBeNull();
  expect(await verify(async () => { throw new Error('bad'); })).toBeNull();
  await expect(verify(async () => ({ data: null, error: { name: 'AuthRetryableFetchError' } })))
    .rejects.toMatchObject({ status: 503 });
});

test('settings errors name the setting, not its value', () => {
  expect(() => loadConfig({
    SUPABASE_URL: 'https://x.supabase.co', GEMINI_API_KEY: 'k', SUPABASE_SECRET_KEY: 'sb_publishable_x',
  })).toThrow('Missing or invalid settings: SUPABASE_SECRET_KEY.');
  expect(() => loadConfig({ SUPABASE_URL: 'hunter2', GEMINI_API_KEY: '' })).toThrow(
    'Missing or invalid settings: GEMINI_API_KEY, SUPABASE_URL, SUPABASE_SECRET_KEY.',
  );
});
