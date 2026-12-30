import JSZip from 'jszip';

import { createApp } from '../src/app.js';
import { HttpError } from '../src/errors.js';

/** An app with fakes for Supabase and Gemini. `answers` are the AI's replies. */
export function testApp({ answers = [], limit = 10, ...options } = {}) {
  const logs = [];
  const log = (...args) => logs.push(args);
  const calls = [];
  const state = { used: 0 };
  const app = createApp({
    verifyToken: async (token) => (token.startsWith('good') ? { id: token } : null),
    usage: {
      async take() {
        if (state.used >= limit) throw new HttpError(402, 'limit_reached', 'limit');
        state.used += 1;
        return { used: state.used, limit };
      },
      async giveBack() { state.used -= 1; },
    },
    generate: async (request) => {
      calls.push(request);
      const answer = answers.shift();
      if (answer instanceof Error) throw answer;
      return request.schema.parse(answer);
    },
    logger: { info: log, error: log, warn: log },
    ...options,
  });
  return { app, calls, state, logs };
}

export const resume = (changes = {}) => ({
  summary: 'Backend developer.',
  skills: 'Node.js, SQL',
  education: [{ institution: 'KTU', degree: 'BTech', year: '2024' }],
  experience: [{ company: 'Acme', role: 'Developer', description: 'Cut load time by 40%' }],
  projects: [], certifications: [], languages: [],
  ...changes,
});

/** A small but valid one-page PDF. */
export function pdf(text) {
  const stream = `BT /F1 12 Tf 40 700 Td (${text}) Tj ET`;
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
    `<< /Length ${stream.length} >>\nstream\n${stream}\nendstream`,
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  let file = '%PDF-1.4\n';
  const offsets = objects.map((object, i) => {
    const at = file.length;
    file += `${i + 1} 0 obj\n${object}\nendobj\n`;
    return at;
  });
  const xref = file.length;
  file += `xref\n0 6\n0000000000 65535 f \n${offsets.map((o) => `${String(o).padStart(10, '0')} 00000 n \n`).join('')}`;
  return Buffer.from(`${file}trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF`);
}

export function docx(body) {
  const zip = new JSZip();
  zip.file('[Content_Types].xml', '<?xml version="1.0"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>');
  zip.file('_rels/.rels', '<?xml version="1.0"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="r1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>');
  zip.file('word/document.xml', `<?xml version="1.0"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>${body}</w:t></w:r></w:p></w:body></w:document>`);
  return zip.generateAsync({ type: 'nodebuffer', compression: 'DEFLATE' });
}
