import { z } from 'zod';

import { scoreResume } from './atsScorer.js';
import { mentions, resumeText, unique } from './keywords.js';

const clean = (text) => text.trim().slice(0, 5000);

/** The AI features, on top of `generate` from gemini.js. */
export function createWriter(generate) {
  return {
    async improveSummary(body) {
      const { summary } = await generate({
        instructions: `You improve the professional summary of a resume.
Write 2 to 4 sentences, at most 80 words, without "I" and without clichés. If "summary" is empty, write one from the skills and experience.`,
        data: body,
        schema: z.object({ summary: z.string().trim().min(1) }),
      });
      return { suggestion: clean(summary) };
    },

    async improveBullets(body) {
      const { bullets } = await generate({
        instructions: `You improve the description of one job in a resume.
Return 2 to 6 bullet points without bullet characters. Start each with a strong verb and keep it under 30 words. Do not add results or numbers that the description does not have.`,
        data: body,
        schema: z.object({ bullets: z.array(z.string().trim().min(1)).min(1) }),
      });
      const lines = bullets.map((b) => b.replace(/^[\s•*-]+/, '').replace(/\s+/g, ' '));
      return { suggestion: clean(lines.filter(Boolean).join('\n')) };
    },

    async tailor({ resume, jobDescription }) {
      const answer = await generate({
        instructions: `You adapt a resume to a job description, using only what the resume already says.
"summary": the professional summary rewritten for this job, at most 80 words.
"skills": the skills from the resume that matter for this job, most relevant first, spelled as in the resume.
"missingSkills": up to 15 skills the job asks for that the resume does not show.`,
        data: { resume, jobDescription },
        schema: z.object({
          summary: z.string().trim().min(1),
          skills: z.array(z.string()),
          missingSkills: z.array(z.string()),
        }),
      });
      // The rules above are a request; this makes sure of it. A skill that is
      // not in the resume may be shown as missing, never as the user's own.
      const text = resumeText(resume);
      const suggested = unique(answer.skills);
      const skills = suggested.filter((s) => mentions(text, s));
      const missingSkills = unique([...answer.missingSkills, ...suggested])
        .filter((s) => !mentions(text, s) && mentions(jobDescription, s))
        .slice(0, 15);
      return { summary: clean(answer.summary), skills, missingSkills };
    },

    async atsScore({ resume, contact, jobDescription }) {
      const answer = await generate({
        instructions: `You compare a resume with a job description, as an applicant tracking system would.
"keywords": 10 to 25 skills, tools, qualifications and job titles from the job description, each copied exactly as written there and at most 4 words long. "required" is true if the job demands it and false if it is a plus.
"fixes": the 5 most useful changes to this resume for this job, most important first, one sentence each. Never suggest claiming something untrue: word missing skills as "If you have ...".`,
        data: { resume, jobDescription },
        schema: z.object({
          keywords: z.array(z.object({ keyword: z.string(), required: z.boolean() })).min(1),
          fixes: z.array(z.string()),
        }),
      });
      return {
        ...scoreResume({ resume, contact, jobDescription, keywords: answer.keywords }),
        fixes: unique(answer.fixes).slice(0, 5),
      };
    },
  };
}
