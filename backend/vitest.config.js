import { defineConfig } from 'vitest/config';

// Reading a file starts a process, which can be slow on a busy computer.
export default defineConfig({ test: { testTimeout: 20_000 } });
