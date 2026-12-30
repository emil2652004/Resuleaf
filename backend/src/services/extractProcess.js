// Runs as its own process: see extractText in resumeParser.js.
import mammoth from 'mammoth';
import { PDFParse } from 'pdf-parse';

const MAX_PAGES = 15;

process.once('message', async ({ type, bytes }) => {
  process.send(await (type === 'pdf' ? readPdf(bytes) : readDocx(bytes)));
});

async function readPdf(bytes) {
  const parser = new PDFParse({ data: new Uint8Array(bytes), isEvalSupported: false });
  return (await parser.getText({ first: MAX_PAGES, pageJoiner: '\n' })).text;
}

async function readDocx(bytes) {
  return (await mammoth.extractRawText({ buffer: Buffer.from(bytes) })).value;
}
