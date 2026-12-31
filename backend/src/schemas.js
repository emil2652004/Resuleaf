import { z } from 'zod';

const line = z.string().trim().max(300).default('');
const text = z.string().trim().max(5000).default('');
const list = (shape) => z.array(z.object(shape)).max(50).default([]);

// A job's location is left out: the AI does not need it.
const experience = list({ company: line, role: line, start: line, end: line, description: text });

/** The parts of the app's `ResumeData` that the AI may see. */
export const resumeSchema = z.object({
  jobTitle: line,
  summary: text,
  skills: text,
  education: list({ institution: line, degree: line, year: line, grade: line }),
  experience,
  projects: list({ title: line, link: line, description: text }),
  certifications: list({ name: line, issuer: line, year: line }),
  languages: list({ name: line, level: line }),
  awards: list({ title: line, issuer: line, year: line, description: text }),
  volunteering: list({ role: line, organization: line, period: line, description: text }),
});

export const improveSummaryBody = z.object({
  summary: text,
  skills: text,
  experience,
}).refine((body) => body.summary || body.skills || body.experience.length > 0, {
  path: ['summary'],
  message: 'write a summary, or add skills or experience first',
});

export const improveBulletsBody = z.object({
  description: z.string().trim().min(1, 'cannot be empty').max(5000),
  role: line,
  company: line,
});

export const jobMatchBody = z.object({
  resume: resumeSchema,
  jobDescription: z.string().trim()
    .min(30, 'paste the full job description')
    .max(15_000, 'too long'),
});

/** Email and phone are not part of `resumeSchema`: the AI does not need them. */
export const contactSchema = z.object({
  email: z.string().default(''),
  phone: z.string().default(''),
});
