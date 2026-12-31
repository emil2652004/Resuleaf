import { fork } from 'node:child_process';

import { z } from 'zod';

import { HttpError } from '../errors.js';

const MAX_TEXT = 40_000;
const MAX_UNZIPPED = 50 * 1024 * 1024;
const TIMEOUT_MS = 15_000;
const MAX_RUNNING = 4;

let running = 0;

const unreadable = () => new HttpError(422, 'unreadable_file',
  'No text could be read from this file. Scanned or protected files do not work.');

/** Goes by the content: the name and type an uploader claims prove nothing. */
export function detectType(buffer) {
  if (buffer.subarray(0, 1024).includes('%PDF-')) return 'pdf';
  if (buffer.subarray(0, 4).equals(Buffer.from('PK\x03\x04', 'latin1'))
    && buffer.includes('word/document.xml')) return 'docx';
  throw new HttpError(415, 'unsupported_file', 'Choose a PDF or DOCX file.');
}

/** The size a zip file says it unpacks to, from its directory of entries. */
export function unzippedSize(buffer) {
  const signature = Buffer.from('PK\x01\x02', 'latin1');
  let total = 0;
  for (let at = buffer.indexOf(signature); at !== -1 && at + 28 <= buffer.length;
    at = buffer.indexOf(signature, at + 4)) {
    total += buffer.readUInt32LE(at + 24);
  }
  return total;
}

/**
 * Reads the text of an uploaded file, which stays in memory and is never
 * written to disk. A separate process does the work, because a file made to
 * hang or crash a parser must only take down its own request. A thread is not
 * enough: pdf-parse loads native code, which can crash the whole process.
 */
export async function extractText(buffer, { timeoutMs = TIMEOUT_MS, maxRunning = MAX_RUNNING } = {}) {
  const type = detectType(buffer);
  if (type === 'docx' && unzippedSize(buffer) > MAX_UNZIPPED) throw unreadable();
  if (running >= maxRunning) {
    throw new HttpError(503, 'busy', 'Too many files are being read. Try again in a minute.');
  }

  running += 1;
  const child = fork(new URL('./extractProcess.js', import.meta.url), {
    serialization: 'advanced',
    execArgv: ['--max-old-space-size=256'],
    // Not the server's secrets. Windows needs SystemRoot to start a process.
    env: process.env.SystemRoot ? { SystemRoot: process.env.SystemRoot } : {},
    // The parsers print warnings that can quote the file.
    stdio: ['ignore', 'ignore', 'ignore', 'ipc'],
  });
  child.once('close', () => { running -= 1; });
  let timer;
  try {
    const text = await new Promise((resolve, reject) => {
      timer = setTimeout(() => reject(new Error('timeout')), timeoutMs);
      child.once('message', resolve);
      child.on('error', reject);
      child.once('exit', () => reject(new Error('no result')));
      child.send({ type, bytes: buffer }, (error) => error && reject(error));
    });
    const tidy = text.replace(/[ \t]+/g, ' ').replace(/\n{3,}/g, '\n\n').trim();
    if (tidy.length < 30) throw new Error('empty');
    return tidy.slice(0, MAX_TEXT);
  } catch (cause) {
    throw Object.assign(unreadable(), { cause });
  } finally {
    clearTimeout(timer);
    child.kill('SIGKILL');
  }
}

const text = z.string();
const parsedResume = z.object({
  name: text,
  jobTitle: text,
  email: text,
  phone: text,
  location: text,
  linkedin: text,
  website: text,
  summary: text,
  skills: z.array(text),
  education: z.array(z.object({ institution: text, degree: text, year: text, grade: text })),
  experience: z.array(z.object({
    company: text, role: text, location: text, start: text, end: text, description: text,
  })),
  projects: z.array(z.object({ title: text, link: text, description: text })),
  certifications: z.array(z.object({ name: text, issuer: text, year: text })),
  languages: z.array(z.object({ name: text, level: text })),
  awards: z.array(z.object({ title: text, issuer: text, year: text, description: text })),
  volunteering: z.array(z.object({
    role: text, organization: text, period: text, description: text,
  })),
  customTitle: text,
  customText: text,
});

function clip(value) {
  if (typeof value === 'string') return value.trim().slice(0, 5000);
  if (Array.isArray(value)) return value.slice(0, 50).map(clip);
  return Object.fromEntries(Object.entries(value).map(([key, v]) => [key, clip(v)]));
}

/** Sorts the text of a resume into the fields of the app's `ResumeData`. */
export async function parseResume(generate, documentText) {
  const answer = await generate({
    instructions: `You copy the content of a resume into fields.
Copy the wording exactly; do not improve or summarise it. Use an empty string or an empty list for anything the resume does not have.
An experience "description" has one line per bullet point, without bullet characters.
"start" and "end" are the dates of a job as written. "end" is exactly "Present" if the person still works there.
"year" and "period" are the year or period as written. "grade" is a GPA, CGPA, percentage or class, with its label.
"jobTitle" is the professional title written near the name, not the title of a job. "website" is a portfolio, GitHub or other personal web address, not LinkedIn.
"customTitle" and "customText" are for a section that fits no other field, such as publications or interests: its heading, and its content with one line per item. If there are several, use "Additional Information" as the heading and start each part of the content with its own heading on a line.`,
    data: { documentText },
    schema: parsedResume,
  });
  // The app keeps skills as one comma-separated text.
  const { skills, customTitle, ...rest } = clip(answer);
  // The app's own limit for this heading.
  return { ...rest, customTitle: customTitle.slice(0, 60), skills: skills.filter(Boolean).join(', ') };
}
