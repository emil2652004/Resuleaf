// A thread of extractProcess.js. Node can limit the memory of JavaScript
// objects, but not of buffers, and a small PDF can unpack into gigabytes of
// those. The parser never pauses while it unpacks, so only another thread can
// notice in time.
import { workerData } from 'node:worker_threads';

setInterval(() => {
  if (process.memoryUsage.rss() > workerData.maxBytes) process.kill(process.pid, 'SIGKILL');
}, 20);
