// Runs as its own process: see extractText in resumeParser.js.
import { Worker } from 'node:worker_threads';

import mammoth from 'mammoth';
import { PDFParse } from 'pdf-parse';

const MAX_PAGES = 15;
// Reading an ordinary resume takes around 100 MB.
const MAX_MEMORY = 400 * 1024 * 1024;

const watch = new Worker(new URL('./memoryWatch.js', import.meta.url), { workerData: { maxBytes: MAX_MEMORY } });
const watching = new Promise((resolve) => { watch.once('online', resolve); });

process.once('message', async ({ type, bytes }) => {
  await watching;
  process.send(await (type === 'pdf' ? readPdf(bytes) : readDocx(bytes)));
});

async function readPdf(bytes) {
  const parser = new PDFParse({ data: new Uint8Array(bytes), isEvalSupported: false });
  return (await parser.getText({ first: MAX_PAGES, pageJoiner: '\n' })).text;
}

async function readDocx(bytes) {
  return (await mammoth.extractRawText({ buffer: Buffer.from(bytes) })).value;
}
