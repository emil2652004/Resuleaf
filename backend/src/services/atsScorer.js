import { mentions, resumeText, unique } from './keywords.js';

const KEYWORD_POINTS = 60;
const SECTION_POINTS = { summary: 5, skills: 10, experience: 10, education: 5 };
const FORMAT_POINTS = 10;
const POINTS_PER_WARNING = 2;

/**
 * Scores a resume from 0 to 100. The AI only names the job's keywords; the
 * counting happens here, so the same input always gets the same score.
 *
 * [keywords] are `{ keyword, required }`.
 */
export function scoreResume({ resume, contact, jobDescription, keywords }) {
  const text = resumeText(resume);
  const required = new Map(keywords.map((k) => [k.keyword.trim().toLowerCase(), k.required]));
  // A keyword the job never mentions would be the AI's own idea.
  const relevant = unique(keywords.map((k) => k.keyword)).filter((k) => mentions(jobDescription, k));
  const matchedKeywords = relevant.filter((k) => mentions(text, k));
  const missingKeywords = relevant.filter((k) => !matchedKeywords.includes(k));

  const weigh = (list) => list.reduce((sum, k) => sum + (required.get(k.toLowerCase()) ? 2 : 1), 0);
  const total = weigh(relevant);
  let score = total === 0 ? 0 : KEYWORD_POINTS * (weigh(matchedKeywords) / total);
  for (const [section, points] of Object.entries(SECTION_POINTS)) {
    if (isFilled(resume[section])) score += points;
  }
  const warnings = findWarnings(resume, contact);
  score += Math.max(0, FORMAT_POINTS - POINTS_PER_WARNING * warnings.length);

  return { score: Math.round(score), matchedKeywords, missingKeywords, warnings };
}

const isFilled = (value) => (Array.isArray(value)
  ? value.some((entry) => Object.values(entry).some((v) => v !== ''))
  : value !== '');

export function findWarnings(resume, contact) {
  const warnings = [];
  if (!/^\S+@\S+\.\S+$/.test(contact.email.trim())) warnings.push('Add a valid email address.');
  if (contact.phone.replace(/\D/g, '').length < 7) warnings.push('Add a phone number.');

  for (const [section, name] of [['summary', 'summary'], ['skills', 'skills list'],
    ['experience', 'work experience'], ['education', 'education']]) {
    if (!isFilled(resume[section])) warnings.push(`Your ${name} is empty.`);
  }

  const words = (text) => text.split(/\s+/).filter(Boolean).length;
  if (words(resume.summary) > 100) warnings.push('Shorten your summary to under 100 words.');
  for (const { role, company, description } of resume.experience) {
    const name = role || company || 'One job';
    if ((role || company) && !description) warnings.push(`${name}: describe what you did.`);
    if (words(description) > 40 && !description.includes('\n')) {
      warnings.push(`${name}: split the description into separate lines.`);
    }
    if (description && !/\d/.test(description)) {
      warnings.push(`${name}: add a number that shows your results, if you have one.`);
    }
  }
  if (words(resumeText(resume)) > 1000) {
    warnings.push('Your resume is long. Aim for one or two pages.');
  }
  return warnings;
}
