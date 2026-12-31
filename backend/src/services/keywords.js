const escape = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

/** Whether [keyword] is in [text] as whole words, ignoring case. */
export function mentions(text, keyword) {
  const words = keyword.trim().split(/[\s-]+/).filter(Boolean).map(escape);
  if (words.length === 0) return false;
  // Not \b, which would find "C" in "C++" and miss "C++" altogether.
  const pattern = `(?<![\\p{L}\\p{N}])${words.join('[\\s-]+')}(?![\\p{L}\\p{N}+#])`;
  return new RegExp(pattern, 'iu').test(text);
}

/** Without blanks and repeats. */
export function unique(keywords) {
  const seen = new Set();
  return keywords.map((k) => k.trim()).filter((k) => {
    const key = k.toLowerCase();
    return key !== '' && !seen.has(key) && seen.add(key);
  });
}

/** All the text of a resume, for finding keywords in. */
export function resumeText(resume) {
  const parts = [resume.jobTitle ?? '', resume.summary, resume.skills];
  for (const section of ['education', 'experience', 'projects', 'certifications', 'languages',
    'awards', 'volunteering']) {
    for (const entry of resume[section] ?? []) parts.push(...Object.values(entry));
  }
  return parts.join('\n');
}
